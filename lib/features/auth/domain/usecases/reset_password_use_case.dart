import 'package:seba/features/auth/domain/repositories/authentication_repository.dart';

class ResetPasswordUseCase {
  const ResetPasswordUseCase(this._repository);

  final AuthenticationRepository _repository;

  Future<void> call(String email) => _repository.resetPassword(email);
}
