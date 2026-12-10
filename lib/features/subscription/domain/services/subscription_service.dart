// lib/features/subscription/domain/services/subscription_service.dart
import 'package:seba/features/subscription/domain/models/subscription_model.dart';
import 'package:seba/features/subscription/domain/models/subscription_account.dart';
import 'package:seba/features/subscription/domain/models/subscription_code_model.dart';
import 'package:seba/features/subscription/domain/models/subscription_user.dart';
import 'package:seba/features/subscription/domain/repositories/subscription_repository.dart';

class SubscriptionService {
  final SubscriptionRepository _repository;

  SubscriptionService({required SubscriptionRepository repository})
    : _repository = repository;

  Future<SubscriptionAccount?> getCurrentAccount() {
    return _repository.getCurrentAccount();
  }

  Stream<List<SubscriptionUser>> watchUsers({required int limit}) =>
      _repository.watchUsers(limit: limit);

  Future<SubscriptionUser?> getUser(String uid) => _repository.getUser(uid);

  Future<void> updateUserEmail(String uid, String email) {
    return _repository.updateUserEmail(uid, email);
  }

  Future<void> updateUserName(String uid, String name) {
    return _repository.updateUserName(uid, name);
  }

  Future<void> deleteUser(String uid) => _repository.deleteUser(uid);

  Stream<List<SubscriptionCodeModel>> watchSubscriptionCodes() {
    return _repository.watchSubscriptionCodes();
  }

  Future<void> updateSubscriptionCodeAndSyncTeacher({
    required String codeDocId,
    required String plan,
    required int durationDays,
    required int maxAssistants,
    required String? usedByUid,
  }) {
    return _repository.updateSubscriptionCodeAndSyncTeacher(
      codeDocId: codeDocId,
      plan: plan,
      durationDays: durationDays,
      maxAssistants: maxAssistants,
      usedByUid: usedByUid,
    );
  }

  Future<void> deleteSubscriptionCode(String codeDocId) {
    return _repository.deleteSubscriptionCode(codeDocId);
  }

  String generateRandomCode({int length = 6}) {
    return _repository.generateRandomCode(length: length);
  }

  Future<void> createSubscriptionCode({
    required String code,
    required int durationDays,
    required String plan,
    required int maxAssistants,
  }) {
    return _repository.createSubscriptionCode(
      code: code,
      durationDays: durationDays,
      plan: plan,
      maxAssistants: maxAssistants,
    );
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
