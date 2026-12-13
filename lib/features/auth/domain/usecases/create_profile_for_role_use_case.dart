import 'package:seba/features/auth/domain/repositories/authentication_repository.dart';

/// بتنشئ مستند الحساب بالدور اللي المستخدم اختاره وأكده بنفسه.
class CreateProfileForRoleUseCase {
  const CreateProfileForRoleUseCase(this._repository);

  final AuthenticationRepository _repository;

  Future<void> call({required String role}) =>
      _repository.createProfileForRole(role: role);
}
