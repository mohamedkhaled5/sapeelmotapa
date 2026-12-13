import 'package:seba/features/auth/domain/entities/google_sign_in_outcome.dart';
import 'package:seba/features/auth/domain/entities/registered_user.dart';

abstract interface class AuthenticationRepository {
  String? get currentUserEmail;

  Future<void> resendCurrentUserVerificationEmail();

  Future<bool?> refreshCurrentUserEmailVerification();

  Future<void> signOut();

  Future<RegisteredUser> registerTeacher({
    required String name,
    required String email,
    required String password,
  });

  Future<RegisteredUser> registerAssistant({
    required String name,
    required String email,
    required String password,
    required String inviteCode,
  });

  /// بيسجل الدخول بجوجل ويرجع هل الحساب له مستند موجود ولا لأ.
  /// مش بينشئ أي مستند: الدور بيتحدد بعد كده، ولو الحساب موجود بيدخل
  /// على طول من غير أي سؤال عن الدور.
  Future<GoogleSignInOutcome> signInWithGoogle();

  /// بينشئ مستند الحساب بالدور اللي المستخدم اختاره وأكده بنفسه.
  /// لو المستند موجود بالفعل بيرجع من غير ما يغيّر الدور.
  Future<void> createProfileForRole({required String role});

  Future<void> signOutGoogle();

  Future<void> login({required String email, required String password});

  Future<void> resendVerificationEmail({
    required String email,
    required String password,
  });

  Future<void> resetPassword(String email);
}
