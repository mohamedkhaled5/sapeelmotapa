import 'package:seba/features/auth/domain/repositories/teacher_subscription_registration_repository.dart';

class RegisterTeacherWithSubscriptionCodeUseCase {
  const RegisterTeacherWithSubscriptionCodeUseCase(this._repository);

  final TeacherSubscriptionRegistrationRepository _repository;

  Future<void> call({
    required String name,
    required String email,
    required String password,
    required String subscriptionCode,
  }) {
    return _repository.register(
      name: name,
      email: email,
      password: password,
      subscriptionCode: subscriptionCode,
    );
  }
}
