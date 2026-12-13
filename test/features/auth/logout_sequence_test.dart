// ترتيب تسجيل الخروج.
//
// الهدف من الاختبارات دي إنها تفشل لو الترتيب اتغيّر: لازم الشجرة اللي
// فيها ستريمات Firestore تتشال والمستمعين يتقفلوا *قبل* ما بيانات
// الاعتماد تتمسح، لأن ده اللي بيمنع permission-denied وقت الخروج.

import 'package:flutter_test/flutter_test.dart';
import 'package:seba/core/session_teardown.dart';
import 'package:seba/features/auth/logout_sequence.dart';

void main() {
  setUp(() => SessionTeardown.end());
  tearDown(() => SessionTeardown.end());

  test('الترتيب: إزالة الشجرة، إغلاق المستمعين، الخروج، مسح الجلسة', () async {
    final steps = <String>[];

    await LogoutSequence(
      unmountUi: () async {
        steps.add('unmount');
        SessionTeardown.begin();
      },
      stopListeners: () async => steps.add('stopListeners'),
      signOut: () async {
        // اللحظة اللي بيتم فيها مسح الاعتماد لازم تكون بعد ما الشجرة
        // اتشالت والمستمعين اتقفلوا.
        expect(SessionTeardown.inProgress, isTrue);
        expect(steps, ['unmount', 'stopListeners']);
        steps.add('signOut');
      },
      clearSession: () => steps.add('clearSession'),
      signOutGoogle: () async => steps.add('signOutGoogle'),
    ).run();

    expect(steps, [
      'unmount',
      'stopListeners',
      'signOut',
      'clearSession',
      'signOutGoogle',
    ]);
    expect(SessionTeardown.inProgress, isFalse);
  });

  test('لو الخروج نفسه فشل، الشجرة بترجع والجلسة ما بتتمسحش', () async {
    final steps = <String>[];

    await expectLater(
      LogoutSequence(
        unmountUi: () async {
          steps.add('unmount');
          SessionTeardown.begin();
        },
        stopListeners: () async => steps.add('stopListeners'),
        signOut: () async {
          steps.add('signOut');
          throw StateError('network');
        },
        clearSession: () => steps.add('clearSession'),
        signOutGoogle: () async => steps.add('signOutGoogle'),
      ).run(),
      throwsA(isA<StateError>()),
    );

    expect(SessionTeardown.inProgress, isFalse);
    expect(steps, ['unmount', 'stopListeners', 'signOut']);
  });

  test('فشل تسجيل خروج جوجل ما بيمنعش الخروج وما بيرميش', () async {
    final errors = <Object>[];
    final steps = <String>[];

    await LogoutSequence(
      unmountUi: () async => steps.add('unmount'),
      stopListeners: () async => steps.add('stopListeners'),
      signOut: () async => steps.add('signOut'),
      clearSession: () => steps.add('clearSession'),
      signOutGoogle: () async {
        steps.add('signOutGoogle');
        throw StateError('google');
      },
      onSignOutGoogleError: errors.add,
    ).run();

    expect(errors, hasLength(1));
    expect(steps, [
      'unmount',
      'stopListeners',
      'signOut',
      'clearSession',
      'signOutGoogle',
    ]);
  });

  test('إغلاق المستمعين بيحصل قبل الخروج حتى لو الشجرة اتشالت الأول', () async {
    final order = <String>[];

    await LogoutSequence(
      unmountUi: () async => order.add('unmount'),
      stopListeners: () async => order.add('stopListeners'),
      signOut: () async => order.add('signOut'),
      clearSession: () {},
      signOutGoogle: () async {},
    ).run();

    expect(order.indexOf('stopListeners'), lessThan(order.indexOf('signOut')));
    expect(order.indexOf('unmount'), lessThan(order.indexOf('signOut')));
  });
}
