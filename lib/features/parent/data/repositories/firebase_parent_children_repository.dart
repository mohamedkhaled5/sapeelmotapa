import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:seba/features/parent/domain/entities/parent_activity.dart';
import 'package:seba/features/parent/domain/entities/parent_child_details.dart';
import 'package:seba/features/parent/domain/entities/child_link.dart';
import 'package:seba/features/parent/domain/repositories/parent_children_repository.dart';
import 'package:seba/model/activity_model_type.dart';
import 'package:seba/model/group_model.dart';
import 'package:seba/model/student_model.dart';

class FirebaseParentChildrenRepository implements ParentChildrenRepository {
  FirebaseParentChildrenRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _children(String parentUid) =>
      _firestore.collection('users').doc(parentUid).collection('children');

  CollectionReference<Map<String, dynamic>> _linkedTeachers(String parentUid) =>
      _firestore
          .collection('users')
          .doc(parentUid)
          .collection('linkedTeachers');

  /// فهرس المدرسين اللي ولي الأمر ليه طالب عندهم. القواعد بتسمح
  /// بكتابته بس لو مستند الطالب موجود، وقراءة المجموعات بتعتمد عليه.
  Future<void> _syncLinkedTeacher({
    required String parentUid,
    required String teacherId,
    required List<String> studentIds,
  }) async {
    final ref = _linkedTeachers(parentUid).doc(teacherId);
    if (studentIds.isEmpty) {
      await ref.delete();
      return;
    }
    await ref.set({
      'teacherId': teacherId,
      'studentIds': studentIds,
      'addedAt': FieldValue.serverTimestamp(),
    });
  }

  /// بيبني الفهرس من مستندات الطلبة الموجودة، عشان أولياء الأمور
  /// القدامى ما يحتاجوش يعيدوا الربط.
  Future<void> _backfillLinkedTeachers(
    String parentUid,
    List<ChildLink> children,
  ) async {
    final byTeacher = <String, List<String>>{};
    for (final child in children) {
      if (child.teacherId.isEmpty || child.studentId.isEmpty) continue;
      byTeacher.putIfAbsent(child.teacherId, () => <String>[]).add(
        child.studentId,
      );
    }
    for (final entry in byTeacher.entries) {
      try {
        await _syncLinkedTeacher(
          parentUid: parentUid,
          teacherId: entry.key,
          studentIds: entry.value,
        );
      } catch (_) {
        // الفهرس ده تحسين للقراءة بس، وفشله ما يمنعش باقي الشاشة.
      }
    }
  }

  @override
  Future<void> addChild({
    required String parentUid,
    required String studentCode,
  }) async {
    final normalizedCode = studentCode.trim().toUpperCase();
    final codeSnapshot = await _firestore
        .collection('studentCodes')
        .doc(normalizedCode)
        .get();
    if (!codeSnapshot.exists) throw const InvalidStudentCodeException();

    final data = codeSnapshot.data()!;
    final expiresAt = data['expiresAt'];
    if (expiresAt is Timestamp && expiresAt.toDate().isBefore(DateTime.now())) {
      throw const InvalidStudentCodeException();
    }
    final teacherId = data['teacherId'] as String?;
    final studentId = data['studentId'] as String?;
    if (teacherId == null || studentId == null) {
      throw const InvalidStudentCodeException();
    }

    await _children(parentUid).doc('${teacherId}_$studentId').set({
      'studentCode': normalizedCode,
      'teacherId': teacherId,
      'studentId': studentId,
      'addedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final existing = await _children(parentUid).get();
    final studentIds = existing.docs
        .where((doc) => doc.data()['teacherId'] == teacherId)
        .map((doc) => doc.data()['studentId'] as String?)
        .whereType<String>()
        .toList();
    await _syncLinkedTeacher(
      parentUid: parentUid,
      teacherId: teacherId,
      studentIds: studentIds,
    );
  }

  @override
  Stream<List<ChildLink>> watchChildren(String parentUid) =>
      _children(parentUid).snapshots().map((snapshot) {
        final children = snapshot.docs
            .map((document) {
              final data = document.data();
              return ChildLink(
                studentCode: data['studentCode'] as String? ?? '',
                teacherId: data['teacherId'] as String? ?? '',
                studentId: data['studentId'] as String? ?? '',
              );
            })
            .toList(growable: false);
        // تحديث الفهرس في الخلفية بدون تعطيل الشاشة.
        unawaited(_backfillLinkedTeachers(parentUid, children));
        return children;
      });

  @override
  Future<void> removeChild({
    required String parentUid,
    required String childDocumentId,
  }) async {
    await _children(parentUid).doc(childDocumentId).delete();
    final existing = await _children(parentUid).get();
    final byTeacher = <String, List<String>>{};
    for (final doc in existing.docs) {
      final data = doc.data();
      final teacherId = data['teacherId'] as String?;
      final studentId = data['studentId'] as String?;
      if (teacherId == null || studentId == null) continue;
      byTeacher.putIfAbsent(teacherId, () => <String>[]).add(studentId);
    }
    await _syncLinkedTeacher(
      parentUid: parentUid,
      teacherId: childDocumentId.split('_').first,
      studentIds: byTeacher[childDocumentId.split('_').first] ?? const [],
    );
  }

  @override
  Future<ParentChildDetails> getChildDetails({
    required String teacherId,
    required String studentId,
  }) async {
    final teacherRef = _firestore.collection('users').doc(teacherId);
    final studentSnapshot = await teacherRef
        .collection('students')
        .doc(studentId)
        .get();
    if (!studentSnapshot.exists) throw StateError('الطالب غير موجود');

    final student = StudentModel.fromFirestore(studentSnapshot);
    final groupSnapshots = await Future.wait(
      student.groupIds.map(
        (id) => teacherRef.collection('groups').doc(id).get(),
      ),
    );
    final groups = groupSnapshots
        .where((snapshot) => snapshot.exists)
        .map((snapshot) {
          final group = GroupModel.fromFirestore(snapshot);
          return ParentGroup(
            id: snapshot.id,
            name: group.name,
            subject: group.subject,
            grade: group.grade,
          );
        })
        .toList(growable: false);

    return ParentChildDetails(
      studentName: student.name,
      teacherName: student.teacherName ?? 'المدرس',
      groupIds: student.groupIds,
      groups: groups,
    );
  }

  @override
  Stream<List<ParentActivity>> watchActivities({
    required String teacherId,
    required String studentId,
  }) {
    return _firestore
        .collection('users')
        .doc(teacherId)
        .collection('students')
        .doc(studentId)
        .collection('activities')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(ActivityModel.fromFirestore)
              .map(
                (activity) => ParentActivity(
                  type: activity.type,
                  date: activity.date,
                  groupId: activity.groupId,
                  attendancePresent: activity.attendancePresent,
                  examName: activity.examName,
                  currentDegree: activity.currentDegree,
                  maxDegree: activity.maxDegree,
                  parentNote: activity.parentNote,
                  isParentNoteVisible: activity.isParentNoteVisible ?? false,
                  studentRating: activity.studentRating,
                ),
              )
              .toList(growable: false),
        );
  }
}
