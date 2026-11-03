class SubscriptionDataException implements Exception {
  const SubscriptionDataException({required this.code, this.message});

  final String code;
  final String? message;
}
