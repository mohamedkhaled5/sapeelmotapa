import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:seba/features/auth/domain/entities/google_sign_in_outcome.dart';
import 'package:seba/features/auth/domain/entities/registered_user.dart';
import 'package:seba/features/auth/domain/exceptions/authentication_exception.dart';
import 'package:seba/features/auth/domain/exceptions/email_verification_exception.dart';
import 'package:seba/features/auth/domain/exceptions/email_verification_required_exception.dart';
import 'package:seba/features/auth/domain/repositories/authentication_repository.dart';
import 'package:seba/features/auth/data/repositories/firebase_invite_code_store.dart';
import 'package:seba/model/user_model.dart';

class FirebaseAuthenticationRepository implements AuthenticationRepository {
  FirebaseAuthenticationRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _googleSignIn = googleSignIn ?? GoogleSignIn.instance,
       _inviteCodeStore = FirebaseInviteCodeStore(firestore: firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;
  final FirebaseInviteCodeStore _inviteCodeStore;
  bool _googleSignInInitialized = false;

  @override
  String? get currentUserEmail => _auth.currentUser?.email;

  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection('users');

  Future<void> _ensureGoogleSignInInitialized() async {
    if (_googleSignInInitialized) return;
    await _googleSignIn.initialize(
      serverClientId:
          '552968748586-0um2u05jt9fd4udu0plguciipla0deii.apps.googleusercontent.com',
    );
    _googleSignInInitialized = true;
  }

  @override
  Future<RegisteredUser> registerTeacher({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final firebaseUser = credential.user!;
    final uid = firebaseUser.uid;
    await firebaseUser.updateDisplayName(name);

    final inviteCode = await _inviteCodeStore.generateUniqueCode(uid);
    final userModel = UserModel(
      uid: uid,
      name: name,
      email: email.trim(),
      role: 'teacher',
      inviteCode: inviteCode,
    );

    await _usersCollection.doc(uid).set(userModel.toJson());
    await firebaseUser.sendEmailVerification();
    await _auth.signOut();

    return RegisteredUser(
      uid: uid,
      name: name,
      email: email.trim(),
      role: 'teacher',
      inviteCode: inviteCode,
    );
  }

  @override
  Future<RegisteredUser> registerAssistant({
    required String name,
    required String email,
    required String password,
    required String inviteCode,
  }) async {
    final teacherId = await _inviteCodeStore.resolveTeacherId(inviteCode);
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final firebaseUser = credential.user!;
    final uid = firebaseUser.uid;
    await firebaseUser.updateDisplayName(name);

    final userModel = UserModel(
      uid: uid,
      name: name,
      email: email.trim(),
      role: 'assistant',
      teacherId: teacherId,
      status: 'pending',
      permissions: kDefaultAssistantPermissions,
    );

    await _usersCollection.doc(uid).set(userModel.toJson());
    await firebaseUser.sendEmailVerification();
    await _auth.signOut();

    return RegisteredUser(
      uid: uid,
      name: name,
      email: email.trim(),
      role: 'assistant',
      teacherId: teacherId,
      status: 'pending',
      permissions: kDefaultAssistantPermissions,
    );
  }

  @override
  Future<GoogleSignInOutcome> signInWithGoogle() async {
    await _ensureGoogleSignInInitialized();

    final GoogleSignInAccount googleUser;
    try {
      googleUser = await _googleSignIn.authenticate();
    } on GoogleSignInException catch (e) {

      rethrow;
    }

    final idToken = googleUser.authentication.idToken;
    final authorization = await googleUser.authorizationClient
        .authorizationForScopes(['email']);

    final credential = GoogleAuthProvider.credential(
      idToken: idToken,
      accessToken: authorization?.accessToken,
    );

    final userCredential = await _auth.signInWithCredential(credential);
    final user = userCredential.user!;
    final userSnapshot = await _usersCollection.doc(user.uid).get();

    // مفيش أي كتابة هنا: لو الحساب موجود بيدخل على طول بدوره المتخزن،
    // ولو جديد المستخدم بيختار دوره بعد كده في شاشة مستقلة.
    return GoogleSignInOutcome(
      uid: user.uid,
      profileExists: userSnapshot.exists,
    );
  }

  @override
  Future<void> createProfileForRole({required String role}) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('مفيش حساب مسجل دخول');
    }

    final userRef = _usersCollection.doc(user.uid);
    // قراءة أخيرة قبل الإنشاء: لو المستند اتعمل في نفس اللحظة (دبل تاب
    // أو إعادة محاولة) بنرجع من غير ما نغيّر الدور المتخزن.
    if ((await userRef.get()).exists) return;

    if (role == 'parent') {
      await userRef.set({
        'uid': user.uid,
        'name': user.displayName ?? '',
        'email': user.email ?? '',
        'role': 'parent',
        'createdAt': FieldValue.serverTimestamp(),
      });
      return;
    }

    final inviteCode = await _inviteCodeStore.generateUniqueCode(user.uid);
    final userModel = UserModel(
      uid: user.uid,
      name: user.displayName ?? '',
      email: user.email ?? '',
      role: 'teacher',
      inviteCode: inviteCode,
    );
    await userRef.set(userModel.toJson());
  }

  @override
  Future<void> signOutGoogle() async {
    await _ensureGoogleSignInInitialized();
    await _googleSignIn.signOut();
  }

  @override
  Future<void> login({required String email, required String password}) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user!;
    await user.reload();
    if (user.providerData.any(
          (provider) => provider.providerId == 'password',
        ) &&
        !(_auth.currentUser?.emailVerified ?? false)) {
      await _auth.signOut();
      throw const EmailVerificationRequiredException();
    }
  }

  @override
  Future<void> resendVerificationEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user!;
    await user.reload();
    final refreshedUser = _auth.currentUser!;
    if (!refreshedUser.emailVerified) {
      await refreshedUser.sendEmailVerification();
    }
    await _auth.signOut();
  }

  @override
  Future<void> resendCurrentUserVerificationEmail() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (error) {
      throw EmailVerificationException.fromAuthCode(error.code);
    }
  }

  @override
  Future<bool?> refreshCurrentUserEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    try {
      await user.reload();
      return _auth.currentUser?.emailVerified;
    } on FirebaseAuthException catch (error) {
      throw EmailVerificationException.fromAuthCode(error.code);
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      throw AuthenticationException.fromAuthCode(error.code);
    }
  }
}
