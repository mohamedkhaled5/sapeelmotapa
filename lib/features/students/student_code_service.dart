import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:seba/core/student_follower_view.dart';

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

    final studentSnapshot = await studentRef.get();
    if (!studentSnapshot.exists) {
      throw StateError('الطالب غير موجود');
    }
    final teacherSnapshot = await _firestore
        .collection('users')
        .doc(teacherId)
        .get();
    final teacherName = teacherSnapshot.data()?['name'] as String?;

    final existingCode = studentSnapshot.data()?['studentCode'] as String?;
    if (existingCode != null && existingCode.isNotEmpty) {
      final oldTeacherName =
          studentSnapshot.data()?['teacherName'] as String?;
      if (teacherName != null && oldTeacherName != teacherName) {
        await studentRef.update({'teacherName': teacherName});
        await StudentFollowerView.syncFromStudentData(
          studentRef,
          studentSnapshot.data() ?? const <String, dynamic>{},
          teacherName: teacherName,
        );
      }
      return existingCode;
    }

    for (var attempt = 0; attempt < 5; attempt++) {
      final candidate = _newCode();
      final codeRef = _firestore.collection('studentCodes').doc(candidate);
      try {
        // من غير قراءة مسبقة: مستند الكود مش موجود، وقراءته مرفوضة
        // بالقواعد لأن resource بيبقى null. الكتابة هنا إنشاء، والقواعد
        // بترفض التعديل على كود موجود، فلو الكود اتصادف مع كود تاني
        // العملية بترجع permission-denied ونجرب كود جديد.
        await codeRef.set({
          'teacherId': teacherId,
          'studentId': studentId,
          'createdAt': FieldValue.serverTimestamp(),
          'expiresAt': Timestamp.fromDate(
            DateTime.now().add(const Duration(days: 365)),
          ),
        });
      } on FirebaseException catch (error) {
        if (error.code == 'permission-denied') continue;
        rethrow;
      }
      await studentRef.update({
        'studentCode': candidate,
        'teacherName': ?teacherName,
      });
      await StudentFollowerView.syncFromStudentData(
        studentRef,
        studentSnapshot.data() ?? const <String, dynamic>{},
        teacherName: teacherName,
      );
      return candidate;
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
