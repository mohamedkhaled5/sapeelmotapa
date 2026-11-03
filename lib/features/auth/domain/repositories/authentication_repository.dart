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

  Future<void> signInWithGoogle();

  Future<void> signOutGoogle();

  Future<void> login({required String email, required String password});

  Future<void> resendVerificationEmail({
    required String email,
    required String password,
  });

  Future<void> resetPassword(String email);
}
