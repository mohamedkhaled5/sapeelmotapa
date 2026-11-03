import 'package:firebase_auth/firebase_auth.dart';
import 'package:seba/features/auth/domain/exceptions/email_verification_required_exception.dart';
import 'package:seba/features/auth/domain/repositories/authentication_repository.dart';

class FirebaseAuthenticationRepository implements AuthenticationRepository {
  FirebaseAuthenticationRepository({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  Future<void> login({required String email, required String password}) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user!;
    await user.reload();
    if (user.providerData.any(
          (provider) => provider.providerId == 'password',
        ) &&
        !(_auth.currentUser?.emailVerified ?? false)) {
      await _auth.signOut();
      throw const EmailVerificationRequiredException();
    }
  }

  @override
  Future<void> resendVerificationEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user!;
    await user.reload();
    final refreshedUser = _auth.currentUser!;
    if (!refreshedUser.emailVerified) {
      await refreshedUser.sendEmailVerification();
    }
    await _auth.signOut();
  }

  @override
  Future<void> resetPassword(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }
}
