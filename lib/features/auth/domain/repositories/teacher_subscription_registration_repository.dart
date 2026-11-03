abstract interface class TeacherSubscriptionRegistrationRepository {
  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String subscriptionCode,
  });
}
