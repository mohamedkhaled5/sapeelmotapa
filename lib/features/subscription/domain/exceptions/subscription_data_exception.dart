class SubscriptionDataException implements Exception {
  const SubscriptionDataException({required this.code, this.message});

  final String code;
  final String? message;

  @override
  String toString() => message == null || message!.isEmpty
      ? 'Firestore error ($code)'
      : 'Firestore error ($code): $message';
}
