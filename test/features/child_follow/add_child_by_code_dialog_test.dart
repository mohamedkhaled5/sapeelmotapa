// نافذة إضافة ابن بكود الطالب.
//
// الاختبارات دي بتغطي الحالة اللي كسرت على الجهاز: النافذة بتتقفل
// والكيبورد مفتوح، فالشاشة اللي فتحتها بترجع قبل ما حركة الخروج تخلص،
// والـ TextField لسه بيتبني. لو الـ controller اتقفل بره النافذة بيطلع
// "A TextEditingController was used after being disposed".

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seba/features/child_follow/add_child_by_code_dialog.dart';

/// شاشة صغيرة بتفتح النافذة بنفس طريقة شاشة متابعة الأبناء.
class _Host extends StatefulWidget {
  const _Host({required this.onResult});

  final void Function(String? code) onResult;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  String? _last;

  Future<void> _open() async {
    final code = await showDialog<String>(
      context: context,
      builder: (context) => const AddChildByCodeDialog(),
    );
    widget.onResult(code);
    if (mounted) setState(() => _last = code);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton(onPressed: _open, child: const Text('افتح')),
            Text('النتيجة: ${_last ?? 'ولا حاجة'}'),
          ],
        ),
      ),
    );
  }
}

void main() {
  Future<void> openDialog(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(home: _Host(onResult: (_) {})),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    expect(find.text('إضافة ابن بكود الطالب'), findsOneWidget);
  }

  testWidgets('الكتابة والتأكيد بترجع الكود من غير أي استثناء', (tester) async {
    String? result;
    await tester.pumpWidget(
      MaterialApp(home: _Host(onResult: (code) => result = code)),
    );

    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'abc123');
    await tester.tap(find.text('إضافة'));
    await tester.pumpAndSettle();

    expect(result, 'abc123');
    expect(tester.takeException(), isNull);
    expect(find.text('إضافة ابن بكود الطالب'), findsNothing);
  });

  testWidgets('الإلغاء بيرجع null ومن غير أي استثناء', (tester) async {
    String? result = 'قبل';
    await tester.pumpWidget(
      MaterialApp(home: _Host(onResult: (code) => result = code)),
    );

    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();

    expect(result, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('القفل والكيبورد مفتوح وحركة الخروج شغالة ما بترميش استثناء', (
    tester,
  ) async {
    // شاشة صغيرة والكيبورد مفتوح: أقرب حالة للجهاز اللي كسر.
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.reset);

    await openDialog(tester);
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byType(TextField), 'xyz789');
    await tester.tap(find.text('إضافة'));

    // إطار واحد بس: النافذة اتقفلت وحركة الخروج لسه ما خلصتش.
    await tester.pump();
    expect(tester.takeException(), isNull);

    // وبعد ما الحركة تخلص.
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    expect(find.text('إضافة ابن بكود الطالب'), findsNothing);
  });

  testWidgets('زر الكيبورد (تم) بيأكد برضه', (tester) async {
    String? result;
    await tester.pumpWidget(
      MaterialApp(home: _Host(onResult: (code) => result = code)),
    );

    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'kbd001');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(result, 'kbd001');
    expect(tester.takeException(), isNull);
  });

  testWidgets('الضغط بره النافذة بيقفلها من غير استثناء', (tester) async {
    String? result = 'قبل';
    await tester.pumpWidget(
      MaterialApp(home: _Host(onResult: (code) => result = code)),
    );

    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(result, isNull);
    expect(tester.takeException(), isNull);
  });
}
