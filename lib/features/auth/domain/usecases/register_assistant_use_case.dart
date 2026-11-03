import 'package:seba/features/auth/domain/entities/registered_user.dart';
import 'package:seba/features/auth/domain/repositories/authentication_repository.dart';

class RegisterAssistantUseCase {
  const RegisterAssistantUseCase(this._repository);

  final AuthenticationRepository _repository;

  Future<RegisteredUser> call({
    required String name,
    required String email,
    required String password,
    required String inviteCode,
  }) {
    return _repository.registerAssistant(
      name: name,
      email: email,
      password: password,
      inviteCode: inviteCode,
    );
  }
}
