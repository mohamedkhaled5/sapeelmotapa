import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:seba/features/parent/domain/exceptions/parent_registration_exception.dart';
import 'package:seba/features/parent/domain/repositories/parent_authentication_repository.dart';

class FirebaseParentAuthenticationRepository
    implements ParentAuthenticationRepository {
  FirebaseParentAuthenticationRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  @override
  Future<void> registerParent({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user!;
      // من غير السطر ده الحساب بيتعمل غير مفعّل، وlogin بيرفض أي حساب
      // غير مفعّل ويعمل signOut: يعني ولي الأمر يدخل أول مرة وبعدها
      // ما يقدرش يدخل تاني.
      await user.sendEmailVerification();
      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': name,
        'email': user.email,
        'role': 'parent',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseAuthException catch (error) {
      throw ParentRegistrationException.fromAuthCode(error.code);
    } on FirebaseException {
      throw const ParentRegistrationException(
        ParentRegistrationFailure.unknown,
      );
    }
  }
}
