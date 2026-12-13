import 'package:seba/features/auth/domain/entities/google_sign_in_outcome.dart';
import 'package:seba/features/auth/domain/repositories/authentication_repository.dart';

class SignInWithGoogleUseCase {
  const SignInWithGoogleUseCase(this._repository);

  final AuthenticationRepository _repository;

  Future<GoogleSignInOutcome> call() => _repository.signInWithGoogle();
}
