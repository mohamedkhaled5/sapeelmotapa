import 'package:flutter/foundation.dart';

/// بيتتبع لحظة تسجيل الخروج الصريح.
///
/// الترتيب في AuthService.logout: الشجرة اللي جواها ستريمات Firestore
/// بتتشال الأول (وكل ستريم بيتقفل مع الـ dispose بتاعه)، وبعدها بيتقفل
/// ستريم خدمة التذكيرات، وبعدها بس بتتمسح بيانات الاعتماد. الفلاج ده هو
/// اللي بيقول لـ AuthWrapper يعرض شاشة الخروج بدل الشجرة، وبيستخدم كمان
/// عشان يحدد إن أي خطأ صلاحية في اللحظة دي هو أثر تفكيك متوقع.
class SessionTeardown {
  SessionTeardown._();

  static final ValueNotifier<bool> isSigningOut = ValueNotifier<bool>(false);

  static bool get inProgress => isSigningOut.value;

  static void begin() => isSigningOut.value = true;

  static void end() => isSigningOut.value = false;
}
