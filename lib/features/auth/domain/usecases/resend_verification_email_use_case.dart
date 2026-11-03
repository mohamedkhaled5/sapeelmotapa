import 'package:seba/features/auth/domain/repositories/authentication_repository.dart';

class ResendVerificationEmailUseCase {
  const ResendVerificationEmailUseCase(this._repository);

  final AuthenticationRepository _repository;

  Future<void> call({required String email, required String password}) {
    return _repository.resendVerificationEmail(
      email: email,
      password: password,
    );
  }
}
