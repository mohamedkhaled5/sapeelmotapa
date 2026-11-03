import 'package:seba/features/parent/data/repositories/firebase_parent_authentication_repository.dart';
import 'package:seba/features/parent/domain/usecases/register_parent_use_case.dart';

class ParentAuthDependencies {
  ParentAuthDependencies._();

  static final _repository = FirebaseParentAuthenticationRepository();
  static final registerParent = RegisterParentUseCase(_repository);
}
