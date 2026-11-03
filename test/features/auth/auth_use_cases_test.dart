import 'package:flutter_test/flutter_test.dart';
import 'package:seba/features/auth/domain/repositories/authentication_repository.dart';
import 'package:seba/features/auth/domain/usecases/login_use_case.dart';
import 'package:seba/features/auth/domain/usecases/resend_verification_email_use_case.dart';
import 'package:seba/features/auth/domain/usecases/reset_password_use_case.dart';

void main() {
  test('login use case forwards credentials to the repository', () async {
    final repository = _FakeAuthenticationRepository();

    await LoginUseCase(
      repository,
    ).call(email: ' teacher@example.com ', password: 'secret');

    expect(repository.loginEmail, ' teacher@example.com ');
    expect(repository.loginPassword, 'secret');
  });

  test(
    'verification use case forwards credentials to the repository',
    () async {
      final repository = _FakeAuthenticationRepository();

      await ResendVerificationEmailUseCase(
        repository,
      ).call(email: ' teacher@example.com ', password: 'secret');

      expect(repository.verificationEmail, ' teacher@example.com ');
      expect(repository.verificationPassword, 'secret');
    },
  );

  test(
    'password reset use case forwards the email to the repository',
    () async {
      final repository = _FakeAuthenticationRepository();

      await ResetPasswordUseCase(repository).call(' teacher@example.com ');

      expect(repository.resetEmail, ' teacher@example.com ');
    },
  );
}

class _FakeAuthenticationRepository implements AuthenticationRepository {
  String? loginEmail;
  String? loginPassword;
  String? verificationEmail;
  String? verificationPassword;
  String? resetEmail;

  @override
  Future<void> login({required String email, required String password}) async {
    loginEmail = email;
    loginPassword = password;
  }

  @override
  Future<void> resendVerificationEmail({
    required String email,
    required String password,
  }) async {
    verificationEmail = email;
    verificationPassword = password;
  }

  @override
  Future<void> resetPassword(String email) async {
    resetEmail = email;
  }
}
