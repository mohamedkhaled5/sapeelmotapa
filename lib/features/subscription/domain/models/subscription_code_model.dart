class SubscriptionCodeModel {
  final String id;
  final String code;
  final int durationDays;
  final String plan;
  final int maxAssistants; //  عدد المساعدين المسموح بانشاء
  final bool used;
  final String? usedBy;
  final DateTime? usedAt;

  SubscriptionCodeModel({
    required this.id,
    required this.code,
    required this.durationDays,
    this.plan = 'Pro',
    this.maxAssistants = 0,
    this.used = false,
    this.usedBy,
    this.usedAt,
  });
}
