enum AuthenticationFailure {
  emailAlreadyInUse,
  weakPassword,
  invalidEmail,
  userNotFound,
  unknown,
}

class AuthenticationException implements Exception {
  const AuthenticationException(this.failure);

  factory AuthenticationException.fromAuthCode(String code) {
    final failure = switch (code) {
      'email-already-in-use' => AuthenticationFailure.emailAlreadyInUse,
      'weak-password' => AuthenticationFailure.weakPassword,
      'invalid-email' => AuthenticationFailure.invalidEmail,
      'user-not-found' => AuthenticationFailure.userNotFound,
      _ => AuthenticationFailure.unknown,
    };
    return AuthenticationException(failure);
  }

  final AuthenticationFailure failure;
}
