import 'package:seba/features/parent/data/repositories/firebase_parent_authentication_repository.dart';
import 'package:seba/features/parent/data/repositories/firebase_parent_session_repository.dart';
import 'package:seba/features/parent/domain/usecases/register_parent_use_case.dart';
import 'package:seba/features/parent/domain/usecases/parent_session_use_cases.dart';

class ParentAuthDependencies {
  ParentAuthDependencies._();

  static final _repository = FirebaseParentAuthenticationRepository();
  static final _sessionRepository = FirebaseParentSessionRepository();
  static final registerParent = RegisterParentUseCase(_repository);
  static final currentSession = GetCurrentParentSessionUseCase(
    _sessionRepository,
  );
  static final signOut = SignOutParentUseCase(_sessionRepository);
}
