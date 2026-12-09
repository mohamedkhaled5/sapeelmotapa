import 'package:cloud_firestore/cloud_firestore.dart';

/// ربط حساب مدرس بأبناءه عند مدرسين تانيين.
/// مفيش هنا أي حاجة من ميزة ولي الأمر: الصلاحية اسمها childFollowEnabled
/// وباقة المدرس بتتحكم فيها بمفتاح childFollow.
class ChildFollowLink {
  const ChildFollowLink({
    required this.teacherId,
    required this.studentId,
    required this.studentCode,
  });

  final String teacherId;
  final String studentId;
  final String studentCode;

  String get documentId => '${teacherId}_$studentId';
}

class ChildFollowService {
  ChildFollowService({FirebaseFirestore? firestore, required this.ownerUid})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  final String ownerUid;

  DocumentReference<Map<String, dynamic>> get _ownerDoc =>
      _firestore.collection('users').doc(ownerUid);

  CollectionReference<Map<String, dynamic>> get _links =>
      _ownerDoc.collection('children');

  CollectionReference<Map<String, dynamic>> get _linkedTeachers =>
      _ownerDoc.collection('linkedTeachers');

  /// بتفعّل الصلاحية على مستند المستخدم لو مش مفعّلة.
  Future<void> ensureEnabled() async {
    final snapshot = await _ownerDoc.get();
    if (snapshot.data()?['childFollowEnabled'] == true) return;
    await _ownerDoc.set({'childFollowEnabled': true}, SetOptions(merge: true));
  }

  Stream<List<ChildFollowLink>> watchLinks() => _links.snapshots().map(
    (snapshot) => snapshot.docs
        .map((doc) {
          final data = doc.data();
          return ChildFollowLink(
            teacherId: data['teacherId'] as String? ?? '',
            studentId: data['studentId'] as String? ?? '',
            studentCode: data['studentCode'] as String? ?? '',
          );
        })
        .toList(growable: false),
  );

  /// بيربط طالب بكود الطالب بتاعه. الكود هو نفس الكود اللي المدرس
  /// بيديه لولي الأمر.
  Future<void> linkWithCode(String code) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) throw const ChildFollowException('من فضلك اكتب كود الطالب');

    final codeSnapshot = await _firestore
        .collection('studentCodes')
        .doc(normalized)
        .get();
    if (!codeSnapshot.exists) {
      throw const ChildFollowException('كود غير صحيح');
    }
    final data = codeSnapshot.data()!;
    final expiresAt = data['expiresAt'];
    if (expiresAt is Timestamp && expiresAt.toDate().isBefore(DateTime.now())) {
      throw const ChildFollowException('الكود ده انتهت صلاحيته، اطلب كود جديد');
    }
    final teacherId = data['teacherId'] as String?;
    final studentId = data['studentId'] as String?;
    if (teacherId == null || studentId == null) {
      throw const ChildFollowException('كود غير صحيح');
    }
    if (teacherId == ownerUid) {
      throw const ChildFollowException('الطالب ده عندك انت، مش محتاج ربط');
    }

    await _links.doc('${teacherId}_$studentId').set({
      'studentCode': normalized,
      'teacherId': teacherId,
      'studentId': studentId,
      'addedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _syncLinkedTeacher(teacherId);
  }

  Future<void> unlink(ChildFollowLink link) async {
    await _links.doc(link.documentId).delete();
    await _syncLinkedTeacher(link.teacherId);
  }

  /// فهرس المدرسين المربوطين، القواعد بتعتمد عليه في قراءة المجموعات.
  Future<void> _syncLinkedTeacher(String teacherId) async {
    final snapshot = await _links.get();
    final studentIds = snapshot.docs
        .where((doc) => doc.data()['teacherId'] == teacherId)
        .map((doc) => doc.data()['studentId'] as String?)
        .whereType<String>()
        .toList();
    final ref = _linkedTeachers.doc(teacherId);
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

  Future<Map<String, dynamic>?> loadStudent(ChildFollowLink link) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(link.teacherId)
        .collection('students')
        .doc(link.studentId)
        .get();
    return snapshot.data();
  }

  Future<List<Map<String, dynamic>>> loadActivities(
    ChildFollowLink link,
  ) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(link.teacherId)
        .collection('students')
        .doc(link.studentId)
        .collection('activities')
        .orderBy('date', descending: true)
        .limit(30)
        .get();
    return snapshot.docs.map((doc) => doc.data()).toList(growable: false);
  }

  Future<List<String>> loadGroupNames(ChildFollowLink link) async {
    final student = await loadStudent(link);
    final groupIds = (student?['groupIds'] as List?)?.whereType<String>() ??
        const <String>[];
    if (groupIds.isEmpty) return const <String>[];
    final names = <String>[];
    for (final groupId in groupIds) {
      final snapshot = await _firestore
          .collection('users')
          .doc(link.teacherId)
          .collection('groups')
          .doc(groupId)
          .get();
      final name = snapshot.data()?['name'] as String?;
      if (name != null && name.isNotEmpty) names.add(name);
    }
    return names;
  }
}

class ChildFollowException implements Exception {
  const ChildFollowException(this.message);

  final String message;

  @override
  String toString() => message;
}
