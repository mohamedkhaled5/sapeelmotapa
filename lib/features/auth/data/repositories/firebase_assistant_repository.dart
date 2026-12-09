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
    final teacherRef = _users.doc(teacherUid);
    final assistantRef = _users.doc(assistantUid);

    // العدّاد approvedAssistantsCount على مستند المدرس هو المرجع، والزيادة
    // بتحصل جوه نفس المعاملة اللي بتقبل المساعد، فمفيش اتنين يعدّوا الحد
    // في نفس اللحظة. لو العدّاد مش موجود (مدرس قديم)، بنحسبه مرة واحدة
    // قبل المعاملة ونبدأ منه؛ بعد أول قبول بقى موجود والقراءة-ثم-الكتابة
    // دي مش بتتكرر.
    final baseline = await _approvedCounterBaseline(teacherUid);

    await _firestore.runTransaction((transaction) async {
      final teacherSnapshot = await transaction.get(teacherRef);
      final assistantSnapshot = await transaction.get(assistantRef);

      if (!assistantSnapshot.exists) {
        throw Exception('طلب المساعد غير موجود.');
      }
      final assistantData = assistantSnapshot.data() ?? {};
      if (assistantData['teacherId'] != teacherUid) {
        throw Exception('طلب المساعد ده مش تابع للمدرس ده.');
      }
      // قبول مكرر لنفس المساعد مايزوّدش العدّاد تاني.
      if (assistantData['status'] == 'approved') return;

      final teacherData = teacherSnapshot.data() ?? {};
      final maxAssistants =
          (teacherData['maxAssistants'] as num?)?.toInt() ?? 2;
      final stored = (teacherData['approvedAssistantsCount'] as num?)?.toInt();
      final approvedCount = stored ?? baseline;

      if (!bypassAssistantLimit && approvedCount >= maxAssistants) {
        throw Exception(
          'وصلت للحد الأقصى المسموح به من المساعدين ($maxAssistants). يُرجى ترقية اشتراكك.',
        );
      }

      transaction.update(teacherRef, {
        'approvedAssistantsCount': approvedCount + 1,
      });
      transaction.update(assistantRef, {
        'status': 'approved',
        'permissions': kDefaultAssistantPermissions,
      });
    });
  }

  /// عدد المساعدين المقبولين دلوقتي، ومصدره العدّاد لو موجود.
  /// الحساب بالاستعلام بيحصل مرة واحدة بس للمدرس اللي لسه من غير عدّاد.
  Future<int> _approvedCounterBaseline(String teacherUid) async {
    final teacherDocument = await _users.doc(teacherUid).get();
    final counter =
        (teacherDocument.data()?['approvedAssistantsCount'] as num?)?.toInt();
    if (counter != null) return counter;
    final approvedAssistants = await _users
        .where('teacherId', isEqualTo: teacherUid)
        .where('status', isEqualTo: 'approved')
        .get();
    return approvedAssistants.docs.length;
  }

  @override
  Future<void> rejectAssistant(String assistantUid) {
    return _users.doc(assistantUid).update({'status': 'rejected'});
  }

  @override
  Future<void> removeAssistant(String assistantUid) async {
    final assistantRef = _users.doc(assistantUid);
    await _firestore.runTransaction((transaction) async {
      final assistantSnapshot = await transaction.get(assistantRef);
      if (!assistantSnapshot.exists) return;

      final assistantData = assistantSnapshot.data() ?? {};
      final teacherId = assistantData['teacherId'] as String?;
      final wasApproved = assistantData['status'] == 'approved';

      // الإزالة بتنقّص العدّاد، بس لو المساعد كان مقبول والعدّاد موجود.
      if (wasApproved && teacherId != null && teacherId.isNotEmpty) {
        final teacherRef = _users.doc(teacherId);
        final teacherSnapshot = await transaction.get(teacherRef);
        final stored =
            (teacherSnapshot.data()?['approvedAssistantsCount'] as num?)
                ?.toInt();
        if (stored != null && stored > 0) {
          transaction.update(teacherRef, {
            'approvedAssistantsCount': stored - 1,
          });
        }
      }

      transaction.update(assistantRef, {
        'status': 'removed',
        'teacherId': FieldValue.delete(),
      });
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
