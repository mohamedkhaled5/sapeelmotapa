class SubscriptionUser {
  const SubscriptionUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.subscriptionEndDate,
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final DateTime? subscriptionEndDate;
}
