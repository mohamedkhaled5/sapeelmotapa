import 'package:firebase_core/firebase_core.dart';

/// أخطاء الصلاحية اللي بتوصل بعد ما الحساب يخرج.
///
/// لما المستخدم يسجّل خروج، الستريمات اللي كانت مفتوحة على Firestore
/// بتتقفل بعد ما بيانات الاعتماد تتمسح، فالسيرفر بيرفضها بـ
/// permission-denied، والخطأ بيوصل للـ zone من غير مستمع. ده مش خلل في
/// التطبيق ومش بيأثر على أي بيانات، فبيتجاهل من البلاغ.
///
/// طول ما الحساب لسه داخل، الدالة بترجع false، يعني نفس الخطأ بيفضل
/// يتبعت للمعالج العادي زي ما هو وما بيتخفيش.
bool isSignOutTeardownError(Object error, {required bool sessionAlive}) {
  if (sessionAlive) return false;
  if (error is! FirebaseException) return false;
  return error.code == 'permission-denied' || error.code == 'unauthenticated';
}
