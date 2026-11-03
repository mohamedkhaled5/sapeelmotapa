import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:seba/features/subscription/domain/models/subscription_model.dart';

class SubscriptionModelMapper {
  const SubscriptionModelMapper._();

  static SubscriptionModel fromMap(Map<String, dynamic> map) {
    return SubscriptionModel(
      active: map['active'] ?? false,
      plan: map['plan'] ?? 'free',
      startDate: (map['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate: (map['endDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      maxAssistants: map['maxAssistants'] ?? 2,
    );
  }

  static Map<String, dynamic> toMap(SubscriptionModel model) {
    return {
      'active': model.active,
      'plan': model.plan,
      'startDate': Timestamp.fromDate(model.startDate),
      'endDate': Timestamp.fromDate(model.endDate),
      'maxAssistants': model.maxAssistants,
    };
  }
}
