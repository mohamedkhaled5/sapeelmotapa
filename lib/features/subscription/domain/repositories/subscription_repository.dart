import 'package:seba/features/subscription/domain/models/subscription_code_model.dart';
import 'package:seba/features/subscription/domain/models/subscription_account.dart';
import 'package:seba/features/subscription/domain/models/subscription_model.dart';
import 'package:seba/features/subscription/domain/models/subscription_user.dart';

abstract interface class SubscriptionRepository {
  Future<SubscriptionAccount?> getCurrentAccount();

  /// المستخدمين لشاشة الإدارة، [limit] مستخدم في الصفحة. الشاشة بتوسّع
  /// الحد لما المستخدم يدوس "تحميل المزيد"، بدل ما تنزّل كل حسابات
  /// التطبيق مرة واحدة.
  Stream<List<SubscriptionUser>> watchUsers({required int limit});

  Future<SubscriptionUser?> getUser(String uid);

  Future<void> updateUserEmail(String uid, String email);

  Future<void> updateUserName(String uid, String name);

  Future<void> deleteUser(String uid);

  Stream<List<SubscriptionCodeModel>> watchSubscriptionCodes();

  Future<void> updateSubscriptionCodeAndSyncTeacher({
    required String codeDocId,
    required String plan,
    required int durationDays,
    required int maxAssistants,
    required String? usedByUid,
  });

  Future<void> deleteSubscriptionCode(String codeDocId);

  String generateRandomCode({int length = 6});

  Future<void> createSubscriptionCode({
    required String code,
    required int durationDays,
    required String plan,
    required int maxAssistants,
  });

  Future<void> registerWithSubscriptionCode({
    required String uid,
    required String name,
    required String email,
    required SubscriptionCodeModel codeModel,
  });

  Future<SubscriptionCodeModel?> getSubscriptionCode(String code);

  Future<SubscriptionModel?> getUserSubscription(String uid);

  Future<void> redeemCodeForExistingUser({
    required String uid,
    required SubscriptionCodeModel codeModel,
  });

  Stream<SubscriptionModel?> streamUserSubscription(String uid);
}
