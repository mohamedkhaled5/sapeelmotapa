import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

/// Creates a stable, human-readable lookup code for one teacher's student.
class StudentCodeService {
  StudentCodeService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  static const _characters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static final Random _random = Random.secure();

  Future<String> ensureStudentCode({
    required String teacherId,
    required String studentId,
  }) async {
    final studentRef = _firestore
        .collection('users')
        .doc(teacherId)
        .collection('students')
        .doc(studentId);

    for (var attempt = 0; attempt < 5; attempt++) {
      final candidate = _newCode();
      final codeRef = _firestore.collection('studentCodes').doc(candidate);
      try {
        return await _firestore.runTransaction<String>((transaction) async {
          final studentSnapshot = await transaction.get(studentRef);
          if (!studentSnapshot.exists) {
            throw StateError('الطالب غير موجود');
          }
          final teacherSnapshot = await transaction.get(
            _firestore.collection('users').doc(teacherId),
          );
          final teacherName = teacherSnapshot.data()?['name'] as String?;
          final existingCode =
              studentSnapshot.data()?['studentCode'] as String?;
          if (existingCode != null && existingCode.isNotEmpty) {
            final oldTeacherName =
                studentSnapshot.data()?['teacherName'] as String?;
            if (teacherName != null && oldTeacherName != teacherName) {
              transaction.update(studentRef, {'teacherName': teacherName});
            }
            return existingCode;
          }

          // cloud_firestore exposes transaction.set rather than DocumentReference.create.
          // Reading the code inside the transaction makes this a create-only write:
          // concurrent claims conflict and the losing transaction is retried.
          final codeSnapshot = await transaction.get(codeRef);
          if (codeSnapshot.exists) throw _CodeCollision();
          // الكود كان مفتاح دائم لسجلات الطفل: أي حد معاه الكود يفضل
          // مرتبط بيه للأبد. بقى صالح سنة من الإصدار. الأكواد القديمة اللي
          // ملهاش expiresAt بتفضل شغالة زي ما هي.
          transaction.set(codeRef, {
            'teacherId': teacherId,
            'studentId': studentId,
            'createdAt': FieldValue.serverTimestamp(),
            'expiresAt': Timestamp.fromDate(
              DateTime.now().add(const Duration(days: 365)),
            ),
          });
          transaction.update(studentRef, {
            'studentCode': candidate,
            'teacherName': ?teacherName,
          });
          return candidate;
        });
      } on _CodeCollision {
        continue;
      }
    }
    throw StateError('تعذر إنشاء كود فريد للطالب بعد خمس محاولات');
  }

  String _newCode() {
    String part() => List.generate(
      4,
      (_) => _characters[_random.nextInt(_characters.length)],
    ).join();
    return 'SBL-${part()}-${part()}';
  }
}

class _CodeCollision implements Exception {}
