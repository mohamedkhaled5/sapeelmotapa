// شاشة اختيار الدور للحساب الجديد: اختيار، تأكيد بالكلمة، وإلغاء.
//
// الغرض إن الاختيار الغلط ما يعملش حساب، وإن الإلغاء ما يعملش حساب
// خالص ويسجّل خروج الحساب اللي لسه مالوش مستند.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seba/features/auth/role_setup_screen.dart';

/// الخانة بتاخد focus وبيظهر فيها مؤشر بيرمش، فـ pumpAndSettle بيستنى
/// للأبد. بنستخدم pump بعدد ثابت من الإطارات بدل كده.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  test('الكلمة بتتطابق بعد توحيد المسافات وأشكال الألف', () {
    expect(roleWordMatches(typed: 'ولي أمر', role: 'parent'), isTrue);
    expect(roleWordMatches(typed: '  ولي   أمر  ', role: 'parent'), isTrue);
    expect(roleWordMatches(typed: 'مدرس', role: 'parent'), isFalse);
    expect(roleWordMatches(typed: 'مدرس', role: 'teacher'), isTrue);
  });

  testWidgets('اختيار ولي أمر وتأكيده بالكلمة بينشئ الحساب بالدور الصح', (
    tester,
  ) async {
    final created = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: RoleSetupScreen(
          onCreateProfile: (role) async => created.add(role),
          onCancel: () {},
        ),
      ),
    );

    expect(find.text('انت مين في التطبيق؟'), findsOneWidget);
    expect(find.text('تأكيد الاختيار'), findsNothing);

    await tester.tap(find.text('ولي أمر'));
    await settle(tester);
    expect(find.text('تأكيد الاختيار'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'ولي أمر');
    await tester.tap(find.text('تأكيد'));
    await settle(tester);

    expect(created, ['parent']);
  });

  testWidgets('كلمة غلط ما بتنشئش حساب وبتعرض خطأ', (tester) async {
    final created = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: RoleSetupScreen(
          onCreateProfile: (role) async => created.add(role),
          onCancel: () {},
        ),
      ),
    );

    await tester.tap(find.text('مدرس'));
    await settle(tester);

    await tester.enterText(find.byType(TextField), 'ولي أمر');
    await tester.tap(find.text('تأكيد'));
    await settle(tester);

    expect(created, isEmpty);
    expect(find.text('الكلمة مش مطابقة، جرّب تاني'), findsOneWidget);
  });

  testWidgets('لو إنشاء الحساب فشل بتفضل الشاشة وبتعرض رسالة', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RoleSetupScreen(
          onCreateProfile: (role) async => throw StateError('denied'),
          onCancel: () {},
        ),
      ),
    );

    await tester.tap(find.text('مدرس'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'مدرس');
    await tester.tap(find.text('تأكيد'));
    await settle(tester);

    expect(find.text('تعذر إنشاء الحساب، جرّب تاني'), findsOneWidget);
    expect(find.text('تأكيد الاختيار'), findsOneWidget);
  });

  testWidgets('الإلغاء بيسجّل خروج الحساب اللي مالوش مستند', (tester) async {
    var cancelled = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: RoleSetupScreen(
          onCreateProfile: (role) async {},
          onCancel: () => cancelled++,
        ),
      ),
    );

    await tester.tap(find.text('إلغاء وتسجيل الخروج'));
    await settle(tester);

    expect(cancelled, 1);
  });
}
