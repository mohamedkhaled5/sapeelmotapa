import 'package:seba/features/auth/data/repositories/firebase_authentication_repository.dart';
import 'package:seba/features/auth/data/repositories/firebase_assistant_repository.dart';
import 'package:seba/features/auth/data/repositories/firebase_teacher_subscription_registration_repository.dart';
import 'package:seba/features/auth/data/repositories/firebase_user_profile_repository.dart';
import 'package:seba/features/auth/domain/usecases/assistant_use_cases.dart';
import 'package:seba/features/auth/domain/usecases/create_profile_for_role_use_case.dart';
import 'package:seba/features/auth/domain/usecases/email_verification_use_cases.dart';
import 'package:seba/features/auth/domain/usecases/user_profile_use_cases.dart';
import 'package:seba/features/auth/domain/usecases/login_use_case.dart';
import 'package:seba/features/auth/domain/usecases/register_assistant_use_case.dart';
import 'package:seba/features/auth/domain/usecases/register_teacher_use_case.dart';
import 'package:seba/features/auth/domain/usecases/register_teacher_with_subscription_code_use_case.dart';
import 'package:seba/features/auth/domain/usecases/resend_verification_email_use_case.dart';
import 'package:seba/features/auth/domain/usecases/reset_password_use_case.dart';
import 'package:seba/features/auth/domain/usecases/sign_in_with_google_use_case.dart';
import 'package:seba/features/auth/domain/usecases/sign_out_google_use_case.dart';
import 'package:seba/features/subscription/data/repositories/subscription_repository.dart'
    as subscription_data;

class AuthDependencies {
  AuthDependencies._();

  static final _authenticationRepository = FirebaseAuthenticationRepository();
  static final _assistantRepository = FirebaseAssistantRepository();
  static final _userProfileRepository = FirebaseUserProfileRepository();
  static final _teacherSubscriptionRegistrationRepository =
      FirebaseTeacherSubscriptionRegistrationRepository(
        subscriptionRepository: subscription_data.SubscriptionRepository(),
      );

  static final login = LoginUseCase(_authenticationRepository);
  static final registerTeacher = RegisterTeacherUseCase(
    _authenticationRepository,
  );
  static final registerTeacherWithSubscriptionCode =
      RegisterTeacherWithSubscriptionCodeUseCase(
        _teacherSubscriptionRegistrationRepository,
      );
  static final registerAssistant = RegisterAssistantUseCase(
    _authenticationRepository,
  );
  static final resendVerificationEmail = ResendVerificationEmailUseCase(
    _authenticationRepository,
  );
  static final currentUserEmail = GetCurrentUserEmailUseCase(
    _authenticationRepository,
  );
  static final resendCurrentUserVerificationEmail =
      ResendCurrentUserVerificationEmailUseCase(_authenticationRepository);
  static final checkCurrentUserEmailVerification =
      CheckCurrentUserEmailVerificationUseCase(_authenticationRepository);
  static final signOutCurrentUser = SignOutCurrentUserUseCase(
    _authenticationRepository,
  );
  static final resetPassword = ResetPasswordUseCase(_authenticationRepository);
  static final signInWithGoogle = SignInWithGoogleUseCase(
    _authenticationRepository,
  );
  static final signOutGoogle = SignOutGoogleUseCase(_authenticationRepository);
  static final createProfileForRole = CreateProfileForRoleUseCase(
    _authenticationRepository,
  );
  static final ensureInviteCode = EnsureInviteCodeUseCase(_assistantRepository);
  static final watchPendingAssistants = WatchPendingAssistantsUseCase(
    _assistantRepository,
  );
  static final watchApprovedAssistants = WatchApprovedAssistantsUseCase(
    _assistantRepository,
  );
  static final approveAssistant = ApproveAssistantUseCase(_assistantRepository);
  static final rejectAssistant = RejectAssistantUseCase(_assistantRepository);
  static final removeAssistant = RemoveAssistantUseCase(_assistantRepository);
  static final updateAssistantPermissions = UpdateAssistantPermissionsUseCase(
    _assistantRepository,
  );
  static final resubmitJoinRequest = ResubmitJoinRequestUseCase(
    _assistantRepository,
  );
  static final unlinkFromTeacher = UnlinkFromTeacherUseCase(
    _assistantRepository,
  );
  static final fetchUserProfile = FetchUserProfileUseCase(
    _userProfileRepository,
  );
  static final watchUserProfile = WatchUserProfileUseCase(
    _userProfileRepository,
  );
  static final watchUserExists = WatchUserExistsUseCase(_userProfileRepository);
  static final updateProfileImage = UpdateProfileImageUseCase(
    _userProfileRepository,
  );
}
