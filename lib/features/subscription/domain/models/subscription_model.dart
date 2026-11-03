// lib/features/subscription/domain/models/subscription_model.dart
class SubscriptionModel {
  final bool active;
  final String plan;
  final DateTime startDate;
  final DateTime endDate;
  final int maxAssistants; //  عدد المساعدين المسموح بيهم (افتراضي 2 مثلاً)
  SubscriptionModel({
    required this.active,
    required this.plan,
    required this.startDate,
    required this.endDate,
    this.maxAssistants = 2,
  });
  bool get isValid => active && DateTime.now().isBefore(endDate);

  /// التحقق المباشر من انتهاء الاشتراك زمنياً
  bool get isExpired => DateTime.now().isAfter(endDate);

  /// هل الاشتراك فعال ومستمر؟
  bool get isCurrentlyActive => active && !isExpired;
}
