import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:seba/model/student_model.dart';

/// نسخة المتابع: مستند جوه مستند الطالب فيه الحقول اللي شاشة متابعة
/// الطالب محتاجاها بس.
///
/// المتابع مش مسموح له يقرا مستند الطالب كامل، لأنه فيه كود الطالب
/// وبيانات ولي الأمر والتليفون. فبيقرا المستند ده بداله. القواعد بتحصر
/// مفاتيحه في الأربعة اللي تحت، فمستحيل يدخل فيه كود أو رقم تليفون.
///
/// كل كتابة على مستند الطالب لازم تكتب النسخة دي في نفس الدفعة، وإلا
/// المتابع يفضل شايف بيانات قديمة.
class StudentFollowerView {
  StudentFollowerView._();

  static const String collectionId = 'followerView';
  static const String documentId = 'profile';

  /// الحقول الوحيدة المسموح بيها في نسخة المتابع.
  static const List<String> fields = <String>[
    'name',
    'groupIds',
    'groupNames',
    'teacherName',
  ];

  static DocumentReference<Map<String, dynamic>> refFor(
    DocumentReference<Map<String, dynamic>> studentRef,
  ) {
    return studentRef.collection(collectionId).doc(documentId);
  }

  /// نسخة المتابع من بيانات مستند الطالب الخام. بتتنادي من الأماكن
  /// اللي بتعدّل حقل واحد بس (اسم المدرس، المجموعات) عشان النسخة
  /// تفضل كاملة من غير ما تتمسح حقول تانية.
  static Map<String, dynamic> viewFromStudentData(
    Map<String, dynamic> data, {
    String? teacherName,
    Map<String, dynamic> extra = const <String, dynamic>{},
  }) {
    final resolvedTeacherName = teacherName ?? data['teacherName'];
    return <String, dynamic>{
      'name': data['name'] ?? '',
      'groupIds': data['groupIds'] ?? const <String>[],
      'teacherName': ?resolvedTeacherName,
      ...extra,
    };
  }

  /// بيكتب نسخة المتابع لوحدها من بيانات الطالب الخام.
  static Future<void> syncFromStudentData(
    DocumentReference<Map<String, dynamic>> studentRef,
    Map<String, dynamic> data, {
    String? teacherName,
    Map<String, dynamic> extra = const <String, dynamic>{},
  }) async {
    await refFor(studentRef).set(
      viewFromStudentData(data, teacherName: teacherName, extra: extra),
      SetOptions(merge: true),
    );
  }

  /// بيكتب مستند الطالب ونسخة المتابع مع بعض في دفعة واحدة، عشان
  /// مايبقاش فيه وقت تكون فيه النسخة قديمة.
  static Future<void> saveStudent({
    required DocumentReference<Map<String, dynamic>> studentRef,
    required StudentModel student,
    bool merge = false,
  }) async {
    final batch = FirebaseFirestore.instance.batch();
    if (merge) {
      batch.set(studentRef, student.toJson(), SetOptions(merge: true));
    } else {
      batch.set(studentRef, student.toJson());
    }
    // merge دايمًا: تعديل جزئي (اسم المدرس أو مجموعات) ما يمسحش الباقي.
    batch.set(
      refFor(studentRef),
      student.followerView(),
      SetOptions(merge: true),
    );
    await batch.commit();
  }
}
