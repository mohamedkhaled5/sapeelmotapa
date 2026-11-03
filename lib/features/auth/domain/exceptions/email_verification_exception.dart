enum EmailVerificationFailure { tooManyRequests, unknown }

class EmailVerificationException implements Exception {
  const EmailVerificationException(this.failure);

  factory EmailVerificationException.fromAuthCode(String code) {
    return EmailVerificationException(
      code == 'too-many-requests'
          ? EmailVerificationFailure.tooManyRequests
          : EmailVerificationFailure.unknown,
    );
  }

  final EmailVerificationFailure failure;
}
