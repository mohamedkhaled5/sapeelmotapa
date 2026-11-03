import 'package:firebase_auth/firebase_auth.dart';
import 'package:seba/features/auth/domain/exceptions/authentication_exception.dart';
import 'package:seba/features/auth/domain/repositories/teacher_subscription_registration_repository.dart';
import 'package:seba/features/subscription/domain/repositories/subscription_repository.dart';

class FirebaseTeacherSubscriptionRegistrationRepository
    implements TeacherSubscriptionRegistrationRepository {
  FirebaseTeacherSubscriptionRegistrationRepository({
    FirebaseAuth? auth,
    required SubscriptionRepository subscriptionRepository,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _subscriptionRepository = subscriptionRepository;

  final FirebaseAuth _auth;
  final SubscriptionRepository _subscriptionRepository;

  @override
  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String subscriptionCode,
  }) async {
    UserCredential? credential;
    var accountDataCreated = false;

    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user!;
      final code = await _subscriptionRepository.getSubscriptionCode(
        subscriptionCode,
      );
      if (code == null || code.used) {
        throw Exception('كود الاشتراك غير صحيح أو تم استخدامه من قبل');
      }

      await _subscriptionRepository.registerWithSubscriptionCode(
        uid: user.uid,
        name: name,
        email: email,
        codeModel: code,
      );
      accountDataCreated = true;
      await user.sendEmailVerification();
      await _auth.signOut();
    } catch (error) {
      if (accountDataCreated) {
        await _auth.signOut();
      } else if (credential?.user != null) {
        try {
          await credential!.user!.delete();
        } catch (_) {}
      }

      if (error is FirebaseAuthException) {
        throw AuthenticationException.fromAuthCode(error.code);
      }
      rethrow;
    }
  }
}
