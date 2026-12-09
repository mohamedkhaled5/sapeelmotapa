import 'package:seba/features/auth/domain/repositories/authentication_repository.dart';

class SignInWithGoogleUseCase {
  const SignInWithGoogleUseCase(this._repository);

  final AuthenticationRepository _repository;

  Future<void> call({required String role}) =>
      _repository.signInWithGoogle(role: role);
}
