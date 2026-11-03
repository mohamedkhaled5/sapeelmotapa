import 'package:seba/features/auth/domain/repositories/authentication_repository.dart';

class SignOutGoogleUseCase {
  const SignOutGoogleUseCase(this._repository);

  final AuthenticationRepository _repository;

  Future<void> call() => _repository.signOutGoogle();
}
