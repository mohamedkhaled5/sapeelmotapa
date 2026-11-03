import 'package:seba/features/parent/domain/entities/parent_session.dart';
import 'package:seba/features/parent/domain/repositories/parent_session_repository.dart';

class GetCurrentParentSessionUseCase {
  const GetCurrentParentSessionUseCase(this._repository);

  final ParentSessionRepository _repository;

  ParentSession? call() => _repository.currentSession;
}

class SignOutParentUseCase {
  const SignOutParentUseCase(this._repository);

  final ParentSessionRepository _repository;

  Future<void> call() => _repository.signOut();
}
