import 'package:seba/features/subscription/data/repositories/subscription_repository.dart';
import 'package:seba/features/subscription/domain/services/subscription_service.dart';

class SubscriptionDependencies {
  const SubscriptionDependencies._();

  static SubscriptionService createService() {
    return SubscriptionService(repository: SubscriptionRepository());
  }
}
