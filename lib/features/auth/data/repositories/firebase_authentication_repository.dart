import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:seba/features/auth/domain/entities/registered_user.dart';
import 'package:seba/features/auth/domain/exceptions/email_verification_required_exception.dart';
import 'package:seba/features/auth/domain/repositories/authentication_repository.dart';
import 'package:seba/model/user_model.dart';

class FirebaseAuthenticationRepository implements AuthenticationRepository {
  FirebaseAuthenticationRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection('users');

  CollectionReference<Map<String, dynamic>> get _inviteCodesCollection =>
      _firestore.collection('inviteCodes');

  Future<String> _generateUniqueInviteCode(String teacherUid) async {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();

    while (true) {
      final code = List.generate(
        6,
        (_) => chars[random.nextInt(chars.length)],
      ).join();

      try {
        await _inviteCodesCollection.doc(code).set({'teacherId': teacherUid});
        return code;
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied') rethrow;
      }
    }
  }

  Future<String> _resolveTeacherIdByInviteCode(String inviteCode) async {
    final doc = await _inviteCodesCollection
        .doc(inviteCode.trim().toUpperCase())
        .get();

    if (!doc.exists) {
      throw Exception('كود المدرس غير صحيح');
    }

    return doc.data()!['teacherId'] as String;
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

    final inviteCode = await _generateUniqueInviteCode(uid);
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
    final teacherId = await _resolveTeacherIdByInviteCode(inviteCode);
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
  Future<void> resetPassword(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }
}
