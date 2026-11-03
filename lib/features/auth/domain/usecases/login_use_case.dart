import 'package:seba/features/auth/domain/repositories/authentication_repository.dart';

class LoginUseCase {
  const LoginUseCase(this._repository);

  final AuthenticationRepository _repository;

  Future<void> call({required String email, required String password}) {
    return _repository.login(email: email, password: password);
  }
}
