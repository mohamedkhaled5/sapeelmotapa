abstract interface class ParentAuthenticationRepository {
  Future<void> registerParent({
    required String name,
    required String email,
    required String password,
  });
}
