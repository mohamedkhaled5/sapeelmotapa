import 'package:seba/core/session_teardown.dart';

/// خطوات تسجيل الخروج بالترتيب.
///
/// الترتيب هو الإصلاح نفسه: بنشيل الشجرة اللي فيها ستريمات Firestore
/// وبنقفل المستمعين قبل ما بيانات الاعتماد تتمسح. العكس هو اللي كان
/// بيخلي Firestore يرفض الستريمات بـ permission-denied وقت الخروج.
///
/// الخطوات مفصولة عن Firebase عشان تتاختبر بترتيبها.
class LogoutSequence {
  LogoutSequence({
    required this.unmountUi,
    required this.stopListeners,
    required this.signOut,
    required this.clearSession,
    required this.signOutGoogle,
    this.onSignOutGoogleError,
  });

  /// بتشيل شجرة الشاشات (وكل ستريم Firestore جواها بيتقفل معاها).
  final Future<void> Function() unmountUi;

  /// بتقفل المستمعين اللي بره الشجرة (خدمة تذكيرات الحصص).
  final Future<void> Function() stopListeners;

  /// بتتمسح بيانات الاعتماد.
  final Future<void> Function() signOut;

  final void Function() clearSession;
  final Future<void> Function() signOutGoogle;
  final void Function(Object error)? onSignOutGoogleError;

  Future<void> run() async {
    await unmountUi();
    await stopListeners();

    try {
      await signOut();
    } finally {
      // لازم يتقفل حتى لو الخروج نفسه فشل، وإلا التطبيق يفضل على
      // شاشة الخروج.
      SessionTeardown.end();
    }

    clearSession();

    try {
      await signOutGoogle();
    } catch (error) {
      onSignOutGoogleError?.call(error);
    }
  }
}
