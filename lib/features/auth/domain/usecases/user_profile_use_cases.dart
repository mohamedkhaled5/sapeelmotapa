import 'dart:io';

import 'package:seba/features/auth/domain/entities/registered_user.dart';
import 'package:seba/features/auth/domain/repositories/user_profile_repository.dart';

class FetchUserProfileUseCase {
  const FetchUserProfileUseCase(this._repository);

  final UserProfileRepository _repository;

  Future<RegisteredUser?> call(String uid) => _repository.fetchUser(uid);
}

class WatchUserProfileUseCase {
  const WatchUserProfileUseCase(this._repository);

  final UserProfileRepository _repository;

  Stream<RegisteredUser?> call(String uid) => _repository.watchUser(uid);
}

class WatchUserExistsUseCase {
  const WatchUserExistsUseCase(this._repository);

  final UserProfileRepository _repository;

  Stream<bool> call(String uid) => _repository.watchUserExists(uid);
}

class UpdateProfileImageUseCase {
  const UpdateProfileImageUseCase(this._repository);

  final UserProfileRepository _repository;

  Future<String> call({required String uid, required File imageFile}) {
    return _repository.updateProfileImage(uid: uid, imageFile: imageFile);
  }
}
