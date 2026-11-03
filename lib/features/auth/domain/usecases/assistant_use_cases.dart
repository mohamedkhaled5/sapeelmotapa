import 'package:seba/features/auth/domain/entities/registered_user.dart';
import 'package:seba/features/auth/domain/repositories/assistant_repository.dart';

class EnsureInviteCodeUseCase {
  const EnsureInviteCodeUseCase(this._repository);

  final AssistantRepository _repository;

  Future<String> call(String teacherUid) =>
      _repository.ensureInviteCode(teacherUid);
}

class WatchPendingAssistantsUseCase {
  const WatchPendingAssistantsUseCase(this._repository);

  final AssistantRepository _repository;

  Stream<List<RegisteredUser>> call(String teacherId) =>
      _repository.pendingAssistants(teacherId);
}

class WatchApprovedAssistantsUseCase {
  const WatchApprovedAssistantsUseCase(this._repository);

  final AssistantRepository _repository;

  Stream<List<RegisteredUser>> call(String teacherId) =>
      _repository.approvedAssistants(teacherId);
}

class ApproveAssistantUseCase {
  const ApproveAssistantUseCase(this._repository);

  final AssistantRepository _repository;

  Future<void> call({
    required String assistantUid,
    required String teacherUid,
    required bool bypassAssistantLimit,
  }) {
    return _repository.approveAssistant(
      assistantUid: assistantUid,
      teacherUid: teacherUid,
      bypassAssistantLimit: bypassAssistantLimit,
    );
  }
}

class RejectAssistantUseCase {
  const RejectAssistantUseCase(this._repository);

  final AssistantRepository _repository;

  Future<void> call(String assistantUid) =>
      _repository.rejectAssistant(assistantUid);
}

class RemoveAssistantUseCase {
  const RemoveAssistantUseCase(this._repository);

  final AssistantRepository _repository;

  Future<void> call(String assistantUid) =>
      _repository.removeAssistant(assistantUid);
}

class UpdateAssistantPermissionsUseCase {
  const UpdateAssistantPermissionsUseCase(this._repository);

  final AssistantRepository _repository;

  Future<void> call(String assistantUid, Map<String, bool> permissions) {
    return _repository.updateAssistantPermissions(assistantUid, permissions);
  }
}

class ResubmitJoinRequestUseCase {
  const ResubmitJoinRequestUseCase(this._repository);

  final AssistantRepository _repository;

  Future<void> call({required String uid, required String inviteCode}) {
    return _repository.resubmitJoinRequest(uid: uid, inviteCode: inviteCode);
  }
}

class UnlinkFromTeacherUseCase {
  const UnlinkFromTeacherUseCase(this._repository);

  final AssistantRepository _repository;

  Future<void> call(String uid) => _repository.unlinkFromTeacher(uid);
}
