import 'dart:io';

import 'package:seba/features/auth/domain/entities/registered_user.dart';
import 'package:seba/features/auth/domain/repositories/user_profile_repository.dart';

class FetchUserProfileUseCase {
  const FetchUserProfileUseCase(this._repository);

  final UserProfileRepository _repository;

  Future<RegisteredUser?> call(String uid) => _repository.fetchUser(uid);
}

class UpdateProfileImageUseCase {
  const UpdateProfileImageUseCase(this._repository);

  final UserProfileRepository _repository;

  Future<String> call({required String uid, required File imageFile}) {
    return _repository.updateProfileImage(uid: uid, imageFile: imageFile);
  }
}
