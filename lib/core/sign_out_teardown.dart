import 'package:firebase_core/firebase_core.dart';

/// أخطاء الصلاحية اللي بتوصل بعد ما الحساب يخرج.
///
/// لما المستخدم يسجّل خروج، الستريمات اللي كانت مفتوحة على Firestore
/// بتتقفل بعد ما بيانات الاعتماد تتمسح، فالسيرفر بيرفضها بـ
/// permission-denied، والخطأ بيوصل للـ zone من غير مستمع. ده مش خلل في
/// التطبيق ومش بيأثر على أي بيانات، فبيتجاهل من البلاغ.
///
/// الدالة دي بتخص نوع الخطأ بس. المستدعي هو اللي بيحدد إنه في وسط خروج
/// صريح (SessionTeardown.inProgress) قبل ما يستخدمها، فأي خطأ بره اللحظة
/// دي - في جلسة شغالة أو بعد الخروج - بيفضل ظاهر زي ما هو.
bool isSignOutTeardownError(Object error) {
  if (error is! FirebaseException) return false;
  return error.code == 'permission-denied' || error.code == 'unauthenticated';
}
