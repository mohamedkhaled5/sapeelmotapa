import 'package:flutter_test/flutter_test.dart';
import 'package:seba/features/auth/domain/entities/registered_user.dart';
import 'package:seba/features/auth/domain/repositories/assistant_repository.dart';
import 'package:seba/features/auth/domain/usecases/assistant_use_cases.dart';

void main() {
  test('invite-code use case forwards the teacher id', () async {
    final repository = _FakeAssistantRepository();

    final code = await EnsureInviteCodeUseCase(repository).call('teacher-1');

    expect(code, 'INVITE1');
    expect(repository.inviteCodeTeacherId, 'teacher-1');
  });

  test('assistant streams are delegated to the matching repository query', () {
    final repository = _FakeAssistantRepository();

    expect(
      WatchPendingAssistantsUseCase(repository).call('teacher-1'),
      same(repository.pendingStream),
    );
    expect(
      WatchApprovedAssistantsUseCase(repository).call('teacher-1'),
      same(repository.approvedStream),
    );
  });

  test('approval forwards admin limit bypass without changing it', () async {
    final repository = _FakeAssistantRepository();

    await ApproveAssistantUseCase(repository).call(
      assistantUid: 'assistant-1',
      teacherUid: 'teacher-1',
      bypassAssistantLimit: true,
    );

    expect(repository.approvedAssistantUid, 'assistant-1');
    expect(repository.approvalTeacherUid, 'teacher-1');
    expect(repository.bypassAssistantLimit, isTrue);
  });

  test('rejoin use case forwards user id and invite code', () async {
    final repository = _FakeAssistantRepository();

    await ResubmitJoinRequestUseCase(
      repository,
    ).call(uid: 'assistant-1', inviteCode: 'ABCD12');

    expect(repository.rejoinUid, 'assistant-1');
    expect(repository.rejoinInviteCode, 'ABCD12');
  });
}

class _FakeAssistantRepository implements AssistantRepository {
  final pendingStream = Stream<List<RegisteredUser>>.value(const []);
  final approvedStream = Stream<List<RegisteredUser>>.value(const []);
  String? inviteCodeTeacherId;
  String? approvedAssistantUid;
  String? approvalTeacherUid;
  bool? bypassAssistantLimit;
  String? rejoinUid;
  String? rejoinInviteCode;

  @override
  Future<String> ensureInviteCode(String teacherUid) async {
    inviteCodeTeacherId = teacherUid;
    return 'INVITE1';
  }

  @override
  Stream<List<RegisteredUser>> pendingAssistants(String teacherId) =>
      pendingStream;

  @override
  Stream<List<RegisteredUser>> approvedAssistants(String teacherId) =>
      approvedStream;

  @override
  Future<void> approveAssistant({
    required String assistantUid,
    required String teacherUid,
    required bool bypassAssistantLimit,
  }) async {
    approvedAssistantUid = assistantUid;
    approvalTeacherUid = teacherUid;
    this.bypassAssistantLimit = bypassAssistantLimit;
  }

  @override
  Future<void> rejectAssistant(String assistantUid) async {}

  @override
  Future<void> removeAssistant(String assistantUid) async {}

  @override
  Future<void> updateAssistantPermissions(
    String assistantUid,
    Map<String, bool> permissions,
  ) async {}

  @override
  Future<void> resubmitJoinRequest({
    required String uid,
    required String inviteCode,
  }) async {
    rejoinUid = uid;
    rejoinInviteCode = inviteCode;
  }

  @override
  Future<void> unlinkFromTeacher(String uid) async {}
}
