class SubscriptionAccount {
  const SubscriptionAccount({
    required this.uid,
    required this.profileExists,
    required this.role,
  });

  final String uid;
  final bool profileExists;
  final String role;
}
