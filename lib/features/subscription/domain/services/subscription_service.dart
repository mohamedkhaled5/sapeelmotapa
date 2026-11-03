// lib/features/subscription/domain/services/subscription_service.dart
import 'package:seba/features/subscription/domain/models/subscription_model.dart';
import 'package:seba/features/subscription/domain/models/subscription_account.dart';
import 'package:seba/features/subscription/domain/repositories/subscription_repository.dart';

class SubscriptionService {
  final SubscriptionRepository _repository;

  SubscriptionService({required SubscriptionRepository repository})
    : _repository = repository;

  Future<SubscriptionAccount?> getCurrentAccount() {
    return _repository.getCurrentAccount();
  }

  /// فحص وتفعيل كود لمدرس مسجل حالياً داخل التطبيق
  // في subscription_service.dart
  Future<void> redeemCode({
    required String uid,
    required String inputCode,
  }) async {
    final cleanCode = inputCode.trim().toUpperCase();

    if (cleanCode.isEmpty) {
      throw Exception('يرجى إدخال كود التفعيل.');
    }

    // 1. البحث عن الكود في قاعدة البيانات
    final codeModel = await _repository.getSubscriptionCode(cleanCode);
    if (codeModel == null) {
      throw Exception(
        'كود التفعيل غير صحيح، يرجى التأكد من الكود وإعادة المحاولة.',
      );
    }

    if (codeModel.used) {
      throw Exception('عذراً، هذا الكود تم استخدامه من قبل.');
    }

    // 2. تطبيق الكود
    await _repository.redeemCodeForExistingUser(uid: uid, codeModel: codeModel);
  }

  /// متابعة حالة اشتراك المستخدم
  Stream<SubscriptionModel?> watchSubscription(String uid) {
    return _repository.streamUserSubscription(uid);
  }

  Future<SubscriptionModel?> getSubscription(String uid) {
    return _repository.getUserSubscription(uid);
  }

  /// التحقق السريع من صلاحية الاشتراك
  bool isSubscriptionValid(SubscriptionModel? subscription) {
    if (subscription == null) return false;
    return subscription.active && subscription.endDate.isAfter(DateTime.now());
  }
}
