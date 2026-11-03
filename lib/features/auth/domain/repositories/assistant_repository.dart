import 'package:seba/features/auth/domain/entities/registered_user.dart';

abstract interface class AssistantRepository {
  Future<String> ensureInviteCode(String teacherUid);

  Stream<List<RegisteredUser>> pendingAssistants(String teacherId);

  Stream<List<RegisteredUser>> approvedAssistants(String teacherId);

  Future<void> approveAssistant({
    required String assistantUid,
    required String teacherUid,
    required bool bypassAssistantLimit,
  });

  Future<void> rejectAssistant(String assistantUid);

  Future<void> removeAssistant(String assistantUid);

  Future<void> updateAssistantPermissions(
    String assistantUid,
    Map<String, bool> permissions,
  );

  Future<void> resubmitJoinRequest({
    required String uid,
    required String inviteCode,
  });

  Future<void> unlinkFromTeacher(String uid);
}
