import 'package:seba/features/subscription/domain/models/subscription_code_model.dart';
import 'package:seba/features/subscription/domain/models/subscription_account.dart';
import 'package:seba/features/subscription/domain/models/subscription_model.dart';

abstract interface class SubscriptionRepository {
  Future<SubscriptionAccount?> getCurrentAccount();

  Future<SubscriptionCodeModel?> getSubscriptionCode(String code);

  Future<SubscriptionModel?> getUserSubscription(String uid);

  Future<void> redeemCodeForExistingUser({
    required String uid,
    required SubscriptionCodeModel codeModel,
  });

  Stream<SubscriptionModel?> streamUserSubscription(String uid);
}
