import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:seba/features/subscription/domain/models/subscription_code_model.dart';

class SubscriptionCodeMapper {
  const SubscriptionCodeMapper._();

  static SubscriptionCodeModel fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? {};
    return SubscriptionCodeModel(
      id: document.id,
      code: data['code'] ?? '',
      durationDays: (data['durationDays'] as num?)?.toInt() ?? 0,
      plan: data['plan'] ?? 'Pro',
      maxAssistants: (data['maxAssistants'] as num?)?.toInt() ?? 2,
      used: data['used'] ?? data['isUsed'] ?? false,
      usedBy: data['usedBy'],
      usedAt: (data['usedAt'] as Timestamp?)?.toDate(),
    );
  }
}
