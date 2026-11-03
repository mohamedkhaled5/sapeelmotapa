import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seba/features/subscription/data/models/subscription_model_mapper.dart';
import 'package:seba/features/subscription/domain/models/subscription_account.dart';
import 'package:seba/features/subscription/domain/models/subscription_code_model.dart';
import 'package:seba/features/subscription/domain/models/subscription_model.dart';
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
  SubscriptionCodeModel? codeToReturn;
  String? lookedUpCode;
  String? redeemedUid;
  SubscriptionCodeModel? redeemedCode;

  @override
  Future<SubscriptionAccount?> getCurrentAccount() async => currentAccount;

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
