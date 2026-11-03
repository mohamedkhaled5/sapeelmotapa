import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseInviteCodeStore {
  FirebaseInviteCodeStore({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _inviteCodes =>
      _firestore.collection('inviteCodes');

  Future<String> generateUniqueCode(String teacherUid) async {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();

    while (true) {
      final code = List.generate(
        6,
        (_) => chars[random.nextInt(chars.length)],
      ).join();

      try {
        await _inviteCodes.doc(code).set({'teacherId': teacherUid});
        return code;
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied') rethrow;
      }
    }
  }

  Future<String> resolveTeacherId(String inviteCode) async {
    final document = await _inviteCodes
        .doc(inviteCode.trim().toUpperCase())
        .get();
    if (!document.exists) throw Exception('كود المدرس غير صحيح');
    return document.data()!['teacherId'] as String;
  }
}
