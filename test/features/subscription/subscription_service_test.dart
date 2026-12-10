import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seba/features/subscription/data/models/subscription_model_mapper.dart';
import 'package:seba/features/subscription/domain/models/subscription_account.dart';
import 'package:seba/features/subscription/domain/models/subscription_code_model.dart';
import 'package:seba/features/subscription/domain/models/subscription_model.dart';
import 'package:seba/features/subscription/domain/models/subscription_user.dart';
import 'package:seba/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:seba/features/subscription/domain/services/subscription_service.dart';

void main() {
  test('subscription mapping round-trips Firestore timestamps', () {
    final subscription = SubscriptionModel(
      active: true,
      plan: 'Pro',
      startDate: DateTime(2026, 1, 1),
      endDate: DateTime(2026, 2, 1),
      maxAssistants: 3,
    );

    final serialized = SubscriptionModelMapper.toMap(subscription);
    final restored = SubscriptionModelMapper.fromMap(serialized);

    expect(serialized['startDate'], isA<Timestamp>());
    expect(serialized['endDate'], isA<Timestamp>());
    expect(restored.active, subscription.active);
    expect(restored.plan, subscription.plan);
    expect(restored.startDate, subscription.startDate);
    expect(restored.endDate, subscription.endDate);
    expect(restored.maxAssistants, subscription.maxAssistants);
  });

  group('SubscriptionService', () {
    late _FakeSubscriptionRepository repository;
    late SubscriptionService service;

    setUp(() {
      repository = _FakeSubscriptionRepository();
      service = SubscriptionService(repository: repository);
    });

    test(
      'normalizes code before lookup and redeems the returned code',
      () async {
        final code = _subscriptionCode();
        repository.codeToReturn = code;

        await service.redeemCode(
          uid: 'teacher-1',
          inputCode: ' sapeel-abc123 ',
        );

        expect(repository.lookedUpCode, 'SAPEEL-ABC123');
        expect(repository.redeemedUid, 'teacher-1');
        expect(repository.redeemedCode, same(code));
      },
    );

    test('loads the current account through the repository', () async {
      const account = SubscriptionAccount(
        uid: 'teacher-1',
        profileExists: true,
        role: 'teacher',
      );
      repository.currentAccount = account;

      expect(await service.getCurrentAccount(), same(account));
    });

    test('user management operations delegate to the repository', () async {
      const user = SubscriptionUser(
        id: 'user-1',
        name: 'Teacher',
        email: 'teacher@example.com',
        role: 'teacher',
      );
      repository.usersToReturn = [user];
      repository.userToReturn = user;

      expect(
        (await service.watchUsers(limit: 40).first).single,
        same(user),
      );
      expect(await service.getUser('user-1'), same(user));

      await service.updateUserEmail('user-1', 'new@example.com');
      await service.updateUserName('user-1', 'Updated');
      await service.deleteUser('user-1');

      expect(repository.requestedUserId, 'user-1');
      expect(repository.updatedEmail, 'new@example.com');
      expect(repository.updatedName, 'Updated');
      expect(repository.deletedUserId, 'user-1');
    });

    test('subscription code management delegates to the repository', () async {
      final code = _subscriptionCode();
      repository.codesToReturn = [code];

      expect((await service.watchSubscriptionCodes().first).single, same(code));

      await service.updateSubscriptionCodeAndSyncTeacher(
        codeDocId: 'code-id',
        plan: 'Pro',
        durationDays: 30,
        maxAssistants: 3,
        usedByUid: 'teacher-1',
      );
      await service.deleteSubscriptionCode('code-id');

      expect(repository.updatedCodeId, 'code-id');
      expect(repository.updatedPlan, 'Pro');
      expect(repository.updatedDurationDays, 30);
      expect(repository.updatedMaxAssistants, 3);
      expect(repository.updatedUsedByUid, 'teacher-1');
      expect(repository.deletedCodeId, 'code-id');
    });

    test('subscription code creation delegates to the repository', () async {
      expect(service.generateRandomCode(length: 8), 'generated-code');

      await service.createSubscriptionCode(
        code: 'SAPEEL-ABC123',
        durationDays: 30,
        plan: 'Pro',
        maxAssistants: 3,
      );

      expect(repository.createdCode, 'SAPEEL-ABC123');
      expect(repository.createdDurationDays, 30);
      expect(repository.createdPlan, 'Pro');
      expect(repository.createdMaxAssistants, 3);
    });

    test('rejects empty codes without querying the repository', () async {
      await expectLater(
        service.redeemCode(uid: 'teacher-1', inputCode: '  '),
        throwsA(isA<Exception>()),
      );

      expect(repository.lookedUpCode, isNull);
    });

    test('rejects missing and previously used codes', () async {
      await expectLater(
        service.redeemCode(uid: 'teacher-1', inputCode: 'SAPEEL-MISSING'),
        throwsA(isA<Exception>()),
      );

      repository.codeToReturn = _subscriptionCode(used: true);
      await expectLater(
        service.redeemCode(uid: 'teacher-1', inputCode: 'SAPEEL-USED'),
        throwsA(isA<Exception>()),
      );

      expect(repository.redeemedUid, isNull);
    });
  });
}

class _FakeSubscriptionRepository implements SubscriptionRepository {
  SubscriptionAccount? currentAccount;
  List<SubscriptionUser> usersToReturn = const [];
  List<SubscriptionCodeModel> codesToReturn = const [];
  SubscriptionUser? userToReturn;
  SubscriptionCodeModel? codeToReturn;
  String? lookedUpCode;
  String? redeemedUid;
  SubscriptionCodeModel? redeemedCode;
  String? requestedUserId;
  String? updatedEmail;
  String? updatedName;
  String? deletedUserId;
  String? updatedCodeId;
  String? updatedPlan;
  int? updatedDurationDays;
  int? updatedMaxAssistants;
  String? updatedUsedByUid;
  String? deletedCodeId;
  String? createdCode;
  int? createdDurationDays;
  String? createdPlan;
  int? createdMaxAssistants;

  @override
  Future<SubscriptionAccount?> getCurrentAccount() async => currentAccount;

  @override
  Stream<List<SubscriptionUser>> watchUsers({required int limit}) =>
      Stream.value(usersToReturn);

  @override
  Future<SubscriptionUser?> getUser(String uid) async {
    requestedUserId = uid;
    return userToReturn;
  }

  @override
  Future<void> updateUserEmail(String uid, String email) async {
    requestedUserId = uid;
    updatedEmail = email;
  }

  @override
  Future<void> updateUserName(String uid, String name) async {
    requestedUserId = uid;
    updatedName = name;
  }

  @override
  Future<void> deleteUser(String uid) async {
    deletedUserId = uid;
  }

  @override
  Stream<List<SubscriptionCodeModel>> watchSubscriptionCodes() {
    return Stream.value(codesToReturn);
  }

  @override
  Future<void> updateSubscriptionCodeAndSyncTeacher({
    required String codeDocId,
    required String plan,
    required int durationDays,
    required int maxAssistants,
    required String? usedByUid,
  }) async {
    updatedCodeId = codeDocId;
    updatedPlan = plan;
    updatedDurationDays = durationDays;
    updatedMaxAssistants = maxAssistants;
    updatedUsedByUid = usedByUid;
  }

  @override
  Future<void> deleteSubscriptionCode(String codeDocId) async {
    deletedCodeId = codeDocId;
  }

  @override
  String generateRandomCode({int length = 6}) => 'generated-code';

  @override
  Future<void> createSubscriptionCode({
    required String code,
    required int durationDays,
    required String plan,
    required int maxAssistants,
  }) async {
    createdCode = code;
    createdDurationDays = durationDays;
    createdPlan = plan;
    createdMaxAssistants = maxAssistants;
  }

  @override
  Future<void> registerWithSubscriptionCode({
    required String uid,
    required String name,
    required String email,
    required SubscriptionCodeModel codeModel,
  }) async {}

  @override
  Future<SubscriptionCodeModel?> getSubscriptionCode(String code) async {
    lookedUpCode = code;
    return codeToReturn;
  }

  @override
  Future<SubscriptionModel?> getUserSubscription(String uid) async => null;

  @override
  Future<void> redeemCodeForExistingUser({
    required String uid,
    required SubscriptionCodeModel codeModel,
  }) async {
    redeemedUid = uid;
    redeemedCode = codeModel;
  }

  @override
  Stream<SubscriptionModel?> streamUserSubscription(String uid) {
    return const Stream.empty();
  }
}

SubscriptionCodeModel _subscriptionCode({bool used = false}) {
  return SubscriptionCodeModel(
    id: 'code-id',
    code: 'SAPEEL-ABC123',
    durationDays: 30,
    used: used,
  );
}
