// بوابة تسجيل الخروج.
//
// الهدف: إثبات إن الشجرة اللي جواها ستريمات Firestore بتتشال (يعني
// الـ dispose بيتنفذ وكل ستريم بيتقفل) قبل ما بيانات الاعتماد تتمسح،
// وبترجع تاني بعد الخروج.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seba/core/session_teardown.dart';
import 'package:seba/features/auth/sign_out_gate.dart';

class _Probe extends StatefulWidget {
  const _Probe();

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  static int disposals = 0;

  @override
  void dispose() {
    disposals++;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Text('الشجرة');
}

void main() {
  setUp(() => SessionTeardown.end());
  tearDown(() => SessionTeardown.end());

  testWidgets('الشجرة بتتشال وقت الخروج وترجع بعده', (tester) async {
    _ProbeState.disposals = 0;

    await tester.pumpWidget(
      const MaterialApp(home: SignOutGate(child: _Probe())),
    );
    expect(find.text('الشجرة'), findsOneWidget);
    expect(_ProbeState.disposals, 0);

    SessionTeardown.begin();
    await tester.pump();

    expect(find.text('الشجرة'), findsNothing);
    expect(find.text('جاري تسجيل الخروج...'), findsOneWidget);
    // ده المهم: الـ dispose اتنفذ، يعني أي ستريم جوه الشجرة اتقفل.
    expect(_ProbeState.disposals, 1);

    SessionTeardown.end();
    await tester.pump();

    expect(find.text('الشجرة'), findsOneWidget);
  });

  testWidgets('البوابة ما بتغيّرش الشجرة وهي مش بتخرج', (tester) async {
    _ProbeState.disposals = 0;

    await tester.pumpWidget(
      const MaterialApp(home: SignOutGate(child: _Probe())),
    );
    await tester.pump();

    expect(find.text('الشجرة'), findsOneWidget);
    expect(find.text('جاري تسجيل الخروج...'), findsNothing);
    expect(_ProbeState.disposals, 0);
    expect(SessionTeardown.inProgress, isFalse);
  });
}
