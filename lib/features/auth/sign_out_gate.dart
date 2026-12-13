import 'package:flutter/material.dart';
import 'package:seba/core/session_teardown.dart';

/// بتشيل الشجرة اللي جواها (وفيها ستريمات Firestore) قبل ما بيانات
/// الاعتماد تتمسح، وبترجّعها بعد ما الخروج يخلص.
///
/// من غير البوابة دي، الشجرة بتفضل مستنية الستريمات وقت signOut،
/// والسيرفر بيرفض الستريمات دي بـ permission-denied بعد ما الاعتماد
/// يتمسح، فيطلع خطأ غير متعامل معاه كل مرة.
class SignOutGate extends StatelessWidget {
  const SignOutGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SessionTeardown.isSigningOut,
      builder: (context, signingOut, child) {
        if (signingOut) return const _SigningOutScreen();
        return child!;
      },
      child: child,
    );
  }
}

class _SigningOutScreen extends StatelessWidget {
  const _SigningOutScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text(
              'جاري تسجيل الخروج...',
              style: TextStyle(fontFamily: 'cairo'),
            ),
          ],
        ),
      ),
    );
  }
}
