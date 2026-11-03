import 'package:seba/features/auth/domain/repositories/authentication_repository.dart';

class GetCurrentUserEmailUseCase {
  const GetCurrentUserEmailUseCase(this._repository);

  final AuthenticationRepository _repository;

  String? call() => _repository.currentUserEmail;
}

class ResendCurrentUserVerificationEmailUseCase {
  const ResendCurrentUserVerificationEmailUseCase(this._repository);

  final AuthenticationRepository _repository;

  Future<void> call() => _repository.resendCurrentUserVerificationEmail();
}

class CheckCurrentUserEmailVerificationUseCase {
  const CheckCurrentUserEmailVerificationUseCase(this._repository);

  final AuthenticationRepository _repository;

  Future<bool?> call() => _repository.refreshCurrentUserEmailVerification();
}

class SignOutCurrentUserUseCase {
  const SignOutCurrentUserUseCase(this._repository);

  final AuthenticationRepository _repository;

  Future<void> call() => _repository.signOut();
}
