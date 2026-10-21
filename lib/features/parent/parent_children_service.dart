import 'package:cloud_firestore/cloud_firestore.dart';

/// Minimal read-only link from a parent account to one teacher's student.
class ChildLink {
  const ChildLink({
    required this.studentCode,
    required this.teacherId,
    required this.studentId,
  });

  final String studentCode;
  final String teacherId;
  final String studentId;

  factory ChildLink.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return ChildLink(
      studentCode: data['studentCode'] as String? ?? '',
      teacherId: data['teacherId'] as String? ?? '',
      studentId: data['studentId'] as String? ?? '',
    );
  }
}

class ParentChildrenService {
  ParentChildrenService({
    required this.parentUid,
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final String parentUid;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _children => _firestore
      .collection('users')
      .doc(parentUid)
      .collection('children');

  Future<void> addChild({required String studentCode}) async {
    final normalizedCode = studentCode.trim().toUpperCase();
    final codeSnapshot = await _firestore
        .collection('studentCodes')
        .doc(normalizedCode)
        .get();
    if (!codeSnapshot.exists) throw const InvalidStudentCodeException();

    final data = codeSnapshot.data()!;
    final teacherId = data['teacherId'] as String?;
    final studentId = data['studentId'] as String?;
    if (teacherId == null || studentId == null) {
      throw const InvalidStudentCodeException();
    }

    // One parent card per (teacher, student); group membership is shown as tabs.
    await _children.doc('${teacherId}_$studentId').set({
      'studentCode': normalizedCode,
      'teacherId': teacherId,
      'studentId': studentId,
      'addedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<List<ChildLink>> childrenStream() => _children.snapshots().map(
    (snapshot) => snapshot.docs.map(ChildLink.fromFirestore).toList(),
  );

  Future<void> removeChild(String childDocId) => _children.doc(childDocId).delete();
}

class InvalidStudentCodeException implements Exception {
  const InvalidStudentCodeException();
}
