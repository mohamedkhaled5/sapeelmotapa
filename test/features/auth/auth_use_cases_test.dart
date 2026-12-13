import 'package:seba/features/auth/domain/entities/google_sign_in_outcome.dart';
import 'package:seba/features/auth/domain/entities/registered_user.dart';
import 'package:seba/features/auth/domain/usecases/create_profile_for_role_use_case.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seba/features/auth/domain/exceptions/authentication_exception.dart';
import 'package:seba/features/auth/domain/exceptions/email_verification_exception.dart';
import 'package:seba/features/auth/domain/repositories/authentication_repository.dart';
import 'package:seba/features/auth/domain/repositories/teacher_subscription_registration_repository.dart';
import 'package:seba/features/auth/domain/usecases/email_verification_use_cases.dart';
import 'package:seba/features/auth/domain/usecases/login_use_case.dart';
import 'package:seba/features/auth/domain/usecases/register_assistant_use_case.dart';
import 'package:seba/features/auth/domain/usecases/register_teacher_use_case.dart';
import 'package:seba/features/auth/domain/usecases/register_teacher_with_subscription_code_use_case.dart';
import 'package:seba/features/auth/domain/usecases/resend_verification_email_use_case.dart';
import 'package:seba/features/auth/domain/usecases/reset_password_use_case.dart';
import 'package:seba/features/auth/domain/usecases/sign_in_with_google_use_case.dart';
import 'package:seba/features/auth/domain/usecases/sign_out_google_use_case.dart';

void main() {
  test(
    'teacher subscription registration use case forwards all registration data',
    () async {
      final repository = _FakeTeacherSubscriptionRegistrationRepository();

      await RegisterTeacherWithSubscriptionCodeUseCase(repository).call(
        name: 'Teacher',
        email: ' teacher@example.com ',
        password: 'secret',
        subscriptionCode: ' CODE-1 ',
      );

      expect(repository.name, 'Teacher');
      expect(repository.email, ' teacher@example.com ');
      expect(repository.password, 'secret');
      expect(repository.subscriptionCode, ' CODE-1 ');
    },
  );

  test('authentication exception maps known Firebase auth errors', () {
    expect(
      AuthenticationException.fromAuthCode('email-already-in-use').failure,
      AuthenticationFailure.emailAlreadyInUse,
    );
    expect(
      AuthenticationException.fromAuthCode('weak-password').failure,
      AuthenticationFailure.weakPassword,
    );
    expect(
      AuthenticationException.fromAuthCode('invalid-email').failure,
      AuthenticationFailure.invalidEmail,
    );
    expect(
      AuthenticationException.fromAuthCode('user-not-found').failure,
      AuthenticationFailure.userNotFound,
    );
    expect(
      AuthenticationException.fromAuthCode('other').failure,
      AuthenticationFailure.unknown,
    );
  });

  test('teacher registration use case forwards registration details', () async {
    final repository = _FakeAuthenticationRepository();

    final user = await RegisterTeacherUseCase(
      repository,
    ).call(name: 'Teacher', email: ' teacher@example.com ', password: 'secret');

    expect(repository.registrationName, 'Teacher');
    expect(repository.registrationEmail, ' teacher@example.com ');
    expect(repository.registrationPassword, 'secret');
    expect(user.role, 'teacher');
  });

  test('assistant registration use case forwards invite code', () async {
    final repository = _FakeAuthenticationRepository();

    final user = await RegisterAssistantUseCase(repository).call(
      name: 'Assistant',
      email: 'assistant@example.com',
      password: 'secret',
      inviteCode: 'ABCD12',
    );

    expect(repository.registrationInviteCode, 'ABCD12');
    expect(user.role, 'assistant');
  });

  test('Google sign-in use case returns whether the profile exists', () async {
    final repository = _FakeAuthenticationRepository(googleProfileExists: false);

    final outcome = await SignInWithGoogleUseCase(repository).call();

    expect(repository.googleSignInCalled, isTrue);
    expect(outcome.uid, 'google-uid');
    expect(outcome.profileExists, isFalse);
  });

  test('Google sign-in use case reports an existing profile', () async {
    final repository = _FakeAuthenticationRepository(googleProfileExists: true);

    final outcome = await SignInWithGoogleUseCase(repository).call();

    expect(outcome.profileExists, isTrue);
  });

  test('create-profile-for-role use case forwards the chosen role', () async {
    final repository = _FakeAuthenticationRepository();

    await CreateProfileForRoleUseCase(repository).call(role: 'parent');

    expect(repository.createdProfileRole, 'parent');
  });

  test('Google sign-out use case delegates to repository', () async {
    final repository = _FakeAuthenticationRepository();

    await SignOutGoogleUseCase(repository).call();

    expect(repository.googleSignOutCalled, isTrue);
  });

  test('email verification use cases delegate to repository', () async {
    final repository = _FakeAuthenticationRepository();

    expect(GetCurrentUserEmailUseCase(repository).call(), 'user@example.com');

    await ResendCurrentUserVerificationEmailUseCase(repository).call();
    expect(repository.currentUserVerificationResendCalled, isTrue);

    expect(
      await CheckCurrentUserEmailVerificationUseCase(repository).call(),
      isTrue,
    );
    expect(repository.currentUserVerificationCheckCalled, isTrue);

    await SignOutCurrentUserUseCase(repository).call();
    expect(repository.signOutCalled, isTrue);
  });

  test('email verification exception maps request throttling', () {
    expect(
      EmailVerificationException.fromAuthCode('too-many-requests').failure,
      EmailVerificationFailure.tooManyRequests,
    );
    expect(
      EmailVerificationException.fromAuthCode('other').failure,
      EmailVerificationFailure.unknown,
    );
  });

  test('login use case forwards credentials to the repository', () async {
    final repository = _FakeAuthenticationRepository();

    await LoginUseCase(
      repository,
    ).call(email: ' teacher@example.com ', password: 'secret');

    expect(repository.loginEmail, ' teacher@example.com ');
    expect(repository.loginPassword, 'secret');
  });

  test(
    'verification use case forwards credentials to the repository',
    () async {
      final repository = _FakeAuthenticationRepository();

      await ResendVerificationEmailUseCase(
        repository,
      ).call(email: ' teacher@example.com ', password: 'secret');

      expect(repository.verificationEmail, ' teacher@example.com ');
      expect(repository.verificationPassword, 'secret');
    },
  );

  test(
    'password reset use case forwards the email to the repository',
    () async {
      final repository = _FakeAuthenticationRepository();

      await ResetPasswordUseCase(repository).call(' teacher@example.com ');

      expect(repository.resetEmail, ' teacher@example.com ');
    },
  );
}

class _FakeTeacherSubscriptionRegistrationRepository
    implements TeacherSubscriptionRegistrationRepository {
  String? name;
  String? email;
  String? password;
  String? subscriptionCode;

  @override
  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String subscriptionCode,
  }) async {
    this.name = name;
    this.email = email;
    this.password = password;
    this.subscriptionCode = subscriptionCode;
  }
}

class _FakeAuthenticationRepository implements AuthenticationRepository {
  _FakeAuthenticationRepository({this.googleProfileExists = true});

  /// هل حساب جوجل ليه مستند موجود؟ الاختبارات بتحدده عشان تغطي الحالتين.
  final bool googleProfileExists;
  String? createdProfileRole;
  String? registrationName;
  String? registrationEmail;
  String? registrationPassword;
  String? registrationInviteCode;
  String? loginEmail;
  String? loginPassword;
  String? verificationEmail;
  String? verificationPassword;
  String? resetEmail;
  bool googleSignInCalled = false;
  bool googleSignOutCalled = false;
  bool currentUserVerificationResendCalled = false;
  bool currentUserVerificationCheckCalled = false;
  bool signOutCalled = false;

  @override
  String? get currentUserEmail => 'user@example.com';

  @override
  Future<void> resendCurrentUserVerificationEmail() async {
    currentUserVerificationResendCalled = true;
  }

  @override
  Future<bool?> refreshCurrentUserEmailVerification() async {
    currentUserVerificationCheckCalled = true;
    return true;
  }

  @override
  Future<void> signOut() async {
    signOutCalled = true;
  }

  @override
  Future<RegisteredUser> registerTeacher({
    required String name,
    required String email,
    required String password,
  }) async {
    registrationName = name;
    registrationEmail = email;
    registrationPassword = password;
    return RegisteredUser(
      uid: 'teacher-id',
      name: name,
      email: email,
      role: 'teacher',
    );
  }

  @override
  Future<RegisteredUser> registerAssistant({
    required String name,
    required String email,
    required String password,
    required String inviteCode,
  }) async {
    registrationName = name;
    registrationEmail = email;
    registrationPassword = password;
    registrationInviteCode = inviteCode;
    return RegisteredUser(
      uid: 'assistant-id',
      name: name,
      email: email,
      role: 'assistant',
    );
  }

  @override
  Future<void> login({required String email, required String password}) async {
    loginEmail = email;
    loginPassword = password;
  }

  @override
  Future<GoogleSignInOutcome> signInWithGoogle() async {
    googleSignInCalled = true;
    return GoogleSignInOutcome(
      uid: 'google-uid',
      profileExists: googleProfileExists,
    );
  }

  @override
  Future<void> createProfileForRole({required String role}) async {
    createdProfileRole = role;
  }

  @override
  Future<void> signOutGoogle() async {
    googleSignOutCalled = true;
  }

  @override
  Future<void> resendVerificationEmail({
    required String email,
    required String password,
  }) async {
    verificationEmail = email;
    verificationPassword = password;
  }

  @override
  Future<void> resetPassword(String email) async {
    resetEmail = email;
  }
}
