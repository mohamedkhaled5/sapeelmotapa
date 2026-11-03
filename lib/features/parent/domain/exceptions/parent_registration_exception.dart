enum ParentRegistrationFailure {
  emailAlreadyInUse,
  weakPassword,
  invalidEmail,
  unknown,
}

class ParentRegistrationException implements Exception {
  const ParentRegistrationException(this.failure);

  factory ParentRegistrationException.fromAuthCode(String code) {
    final failure = switch (code) {
      'email-already-in-use' => ParentRegistrationFailure.emailAlreadyInUse,
      'weak-password' => ParentRegistrationFailure.weakPassword,
      'invalid-email' => ParentRegistrationFailure.invalidEmail,
      _ => ParentRegistrationFailure.unknown,
    };
    return ParentRegistrationException(failure);
  }

  final ParentRegistrationFailure failure;
}
