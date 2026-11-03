abstract interface class AuthenticationRepository {
  Future<void> login({required String email, required String password});

  Future<void> resendVerificationEmail({
    required String email,
    required String password,
  });

  Future<void> resetPassword(String email);
}
