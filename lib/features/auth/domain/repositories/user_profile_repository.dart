import 'dart:io';

import 'package:seba/features/auth/domain/entities/registered_user.dart';

abstract interface class UserProfileRepository {
  Future<RegisteredUser?> fetchUser(String uid);

  Future<String> updateProfileImage({
    required String uid,
    required File imageFile,
  });
}
