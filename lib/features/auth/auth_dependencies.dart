import 'package:seba/features/auth/data/repositories/firebase_authentication_repository.dart';
import 'package:seba/features/auth/domain/usecases/login_use_case.dart';
import 'package:seba/features/auth/domain/usecases/register_assistant_use_case.dart';
import 'package:seba/features/auth/domain/usecases/register_teacher_use_case.dart';
import 'package:seba/features/auth/domain/usecases/resend_verification_email_use_case.dart';
import 'package:seba/features/auth/domain/usecases/reset_password_use_case.dart';

class AuthDependencies {
  AuthDependencies._();

  static final _authenticationRepository = FirebaseAuthenticationRepository();

  static final login = LoginUseCase(_authenticationRepository);
  static final registerTeacher = RegisterTeacherUseCase(
    _authenticationRepository,
  );
  static final registerAssistant = RegisterAssistantUseCase(
    _authenticationRepository,
  );
  static final resendVerificationEmail = ResendVerificationEmailUseCase(
    _authenticationRepository,
  );
  static final resetPassword = ResetPasswordUseCase(_authenticationRepository);
}
