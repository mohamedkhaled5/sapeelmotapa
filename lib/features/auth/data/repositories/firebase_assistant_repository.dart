import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:seba/features/auth/data/repositories/firebase_invite_code_store.dart';
import 'package:seba/features/auth/domain/entities/registered_user.dart';
import 'package:seba/features/auth/domain/repositories/assistant_repository.dart';
import 'package:seba/model/user_model.dart';

class FirebaseAssistantRepository implements AssistantRepository {
  FirebaseAssistantRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _inviteCodeStore = FirebaseInviteCodeStore(firestore: firestore);

  final FirebaseFirestore _firestore;
  final FirebaseInviteCodeStore _inviteCodeStore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  @override
  Future<String> ensureInviteCode(String teacherUid) async {
    final document = await _users.doc(teacherUid).get();
    final existingCode = document.data()?['inviteCode'] as String?;

    if (existingCode != null && existingCode.isNotEmpty) {
      final codeDocument = await _firestore
          .collection('inviteCodes')
          .doc(existingCode)
          .get();
      if (!codeDocument.exists) {
        await _firestore.collection('inviteCodes').doc(existingCode).set({
          'teacherId': teacherUid,
        });
      }
      return existingCode;
    }

    final newCode = await _inviteCodeStore.generateUniqueCode(teacherUid);
    try {
      await _users.doc(teacherUid).update({'inviteCode': newCode});
    } catch (_) {
      // لو تحديث المدرس فشل، الكود كان بيفضل يتيم في القاعدة من غير صاحب.
      // بنحاول نشيله قبل ما نطلع بالخطأ.
      try {
        await _firestore.collection('inviteCodes').doc(newCode).delete();
      } catch (_) {
        // محاولة أخيرة بس؛ الخطأ الأصلي هو اللي بيطلع.
      }
      rethrow;
    }
    return newCode;
  }

  @override
  Stream<List<RegisteredUser>> pendingAssistants(String teacherId) {
    return _assistants(teacherId, 'pending');
  }

  @override
  Stream<List<RegisteredUser>> approvedAssistants(String teacherId) {
    return _assistants(teacherId, 'approved');
  }

  Stream<List<RegisteredUser>> _assistants(String teacherId, String status) {
    return _users
        .where('teacherId', isEqualTo: teacherId)
        .where('status', isEqualTo: status)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((document) {
                final user = UserModel.fromFirestore(document);
                return RegisteredUser(
                  uid: user.uid,
                  name: user.name,
                  email: user.email,
                  role: user.role,
                  teacherId: user.teacherId,
                  status: user.status,
                  permissions: user.permissions,
                );
              })
              .toList(growable: false),
        );
  }

  @override
  Future<void> approveAssistant({
    required String assistantUid,
    required String teacherUid,
    required bool bypassAssistantLimit,
  }) async {
    if (!bypassAssistantLimit) {
      // القراءة والكتابة في transaction واحدة: قراءة العدد وبعدها الكتابة
      // كانت بتسمح لطلبات متزامنة تعدي الحد، والقواعد نفسها مابتفرضهوش.
      await _firestore.runTransaction<void>((transaction) async {
        final teacherDocument = await transaction.get(_users.doc(teacherUid));
        final maxAssistants =
            (teacherDocument.data()?['maxAssistants'] as num?)?.toInt() ?? 2;
        final approvedAssistants = await transaction.get(
          _users
              .where('teacherId', isEqualTo: teacherUid)
              .where('status', isEqualTo: 'approved'),
        );

        if (approvedAssistants.docs.length >= maxAssistants) {
          throw Exception(
            'وصلت للحد الأقصى المسموح به من المساعدين ($maxAssistants). يُرجى ترقية اشتراكك.',
          );
        }

        transaction.update(_users.doc(assistantUid), {
          'status': 'approved',
          'permissions': kDefaultAssistantPermissions,
        });
      });
      return;
    }

    await _users.doc(assistantUid).update({
      'status': 'approved',
      'permissions': kDefaultAssistantPermissions,
    });
  }

  @override
  Future<void> rejectAssistant(String assistantUid) {
    return _users.doc(assistantUid).update({'status': 'rejected'});
  }

  @override
  Future<void> removeAssistant(String assistantUid) {
    return _users.doc(assistantUid).update({
      'status': 'removed',
      'teacherId': FieldValue.delete(),
    });
  }

  @override
  Future<void> updateAssistantPermissions(
    String assistantUid,
    Map<String, bool> permissions,
  ) {
    return _users.doc(assistantUid).update({'permissions': permissions});
  }

  @override
  Future<void> resubmitJoinRequest({
    required String uid,
    required String inviteCode,
  }) async {
    final teacherId = await _inviteCodeStore.resolveTeacherId(inviteCode);
    await _users.doc(uid).update({'teacherId': teacherId, 'status': 'pending'});
  }

  @override
  Future<void> unlinkFromTeacher(String uid) {
    return _users.doc(uid).update({
      'status': 'removed',
      'teacherId': FieldValue.delete(),
      'permissions': {},
    });
  }
}
