// اختبار تسجيل الدخول بجوجل: اختيار الدور ثم كتابة الكلمة للتأكيد.
//
// الغرض من الاختبار ده إنه يفشل لو الـ TextEditingController اتعمل أو
// اتقفل في المكان الغلط، أو لو محتوى النافذة طفح (overflow) على شاشة
// صغيرة مع الكيبورد مفتوح، لأن الاتنين حصلوا فعلاً على جهاز حقيقي.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seba/features/auth/login_screen.dart';

void main() {
  Finder googleButton() => find.text('الدخول بواسطة Google');

  Future<void> openConfirmDialog(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      googleButton(),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(googleButton());
    await tester.pumpAndSettle();
    expect(find.text('انت مين في التطبيق؟'), findsOneWidget);

    await tester.tap(find.text('ولي أمر'));
    await tester.pumpAndSettle();
    expect(find.text('تأكيد الاختيار'), findsOneWidget);
  }

  Finder dialogField() => find.descendant(
    of: find.byType(AlertDialog),
    matching: find.byType(TextField),
  );

  testWidgets('نافذة التأكيد ما بترميش استثناء مع كلمة غلط وبعدين صح', (
    tester,
  ) async {
    // شاشة صغيرة والكيبورد مفتوح: أقرب حالة للجهاز اللي كسر.
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.reset);

    await openConfirmDialog(tester);
    expect(tester.takeException(), isNull);

    // كلمة غلط: النافذة تفضل مفتوحة والخطأ يظهر جواها.
    await tester.enterText(dialogField(), 'مدرس');
    await tester.tap(find.text('تأكيد'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('تأكيد الاختيار'), findsOneWidget);
    expect(find.text('الكلمة مش مطابقة، جرّب تاني'), findsOneWidget);

    // الكلمة الصح: النافذة تقفل من غير أي استثناء.
    await tester.enterText(dialogField(), 'ولي أمر');
    await tester.tap(find.text('تأكيد'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(tester.takeException(), isNull);
    expect(find.text('تأكيد الاختيار'), findsNothing);
  });

  testWidgets('الرجوع من نافذة التأكيد ما بيسجلش دخول', (tester) async {
    await openConfirmDialog(tester);

    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('تأكيد الاختيار'), findsNothing);
  });
}
