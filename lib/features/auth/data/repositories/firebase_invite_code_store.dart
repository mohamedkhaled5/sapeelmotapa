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

    // 10 حروف بدل 6: الكود بيتقرا قبل ما المساعد يعمل حساب، فمفيش تسجيل
    // دخول نحميه بيه. مساحة التخمين بـ 10 حروف من 32 هي 32^10 (حوالي
    // 1.1e15)، فالتخمين بقى مش عملي.
    //
    // محاولات محدودة، ومفيش لف على permission-denied: ده مش تعارض أسماء،
    // ده القواعد بترفض الكتابة، واللف حواليه كان حلقة لا نهائية.
    for (var attempt = 0; attempt < 10; attempt++) {
      final code = List.generate(
        10,
        (_) => chars[random.nextInt(chars.length)],
      ).join();
      final reference = _inviteCodes.doc(code);

      try {
        await _firestore.runTransaction<void>((transaction) async {
          final snapshot = await transaction.get(reference);
          if (snapshot.exists) throw _InviteCodeCollision();
          transaction.set(reference, {'teacherId': teacherUid});
        });
        return code;
      } on _InviteCodeCollision {
        continue;
      }
    }

    throw Exception('تعذر إنشاء كود دعوة فريد بعد 10 محاولات');
  }

  Future<String> resolveTeacherId(String inviteCode) async {
    final document = await _inviteCodes
        .doc(inviteCode.trim().toUpperCase())
        .get();
    if (!document.exists) throw Exception('كود المدرس غير صحيح');
    return document.data()!['teacherId'] as String;
  }
}

class _InviteCodeCollision implements Exception {}
