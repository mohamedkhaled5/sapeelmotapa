import 'package:seba/features/parent/domain/repositories/parent_authentication_repository.dart';

class RegisterParentUseCase {
  const RegisterParentUseCase(this._repository);

  final ParentAuthenticationRepository _repository;

  Future<void> call({
    required String name,
    required String email,
    required String password,
  }) {
    return _repository.registerParent(
      name: name,
      email: email,
      password: password,
    );
  }
}
