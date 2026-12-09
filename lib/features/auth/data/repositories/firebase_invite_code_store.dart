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
      // 10 حروف بدل 6: الكود بيتقرا قبل ما المساعد يعمل حساب، فمفيش
      // تسجيل دخول نحميه بيه. مساحة التخمين بـ 10 حروف من 32 هي 32^10
      // (حوالي 1.1e15)، فالتخمين بقى مش عملي.
      final code = List.generate(
        10,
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
