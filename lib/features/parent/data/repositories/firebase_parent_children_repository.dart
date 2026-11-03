import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:seba/features/parent/domain/entities/child_link.dart';
import 'package:seba/features/parent/domain/repositories/parent_children_repository.dart';

class FirebaseParentChildrenRepository implements ParentChildrenRepository {
  FirebaseParentChildrenRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _children(String parentUid) =>
      _firestore.collection('users').doc(parentUid).collection('children');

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
  }

  @override
  Stream<List<ChildLink>> watchChildren(String parentUid) =>
      _children(parentUid).snapshots().map(
        (snapshot) => snapshot.docs
            .map((document) {
              final data = document.data();
              return ChildLink(
                studentCode: data['studentCode'] as String? ?? '',
                teacherId: data['teacherId'] as String? ?? '',
                studentId: data['studentId'] as String? ?? '',
              );
            })
            .toList(growable: false),
      );

  @override
  Future<void> removeChild({
    required String parentUid,
    required String childDocumentId,
  }) {
    return _children(parentUid).doc(childDocumentId).delete();
  }
}
