import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:seba/features/auth/domain/entities/registered_user.dart';
import 'package:seba/features/auth/domain/repositories/user_profile_repository.dart';
import 'package:seba/features/auth/domain/usecases/user_profile_use_cases.dart';

void main() {
  test('fetch profile use case returns the repository result', () async {
    final user = RegisteredUser(
      uid: 'teacher-1',
      name: 'Teacher',
      email: 'teacher@example.com',
      role: 'teacher',
    );
    final repository = _FakeUserProfileRepository(user: user);

    expect(
      await FetchUserProfileUseCase(repository).call(user.uid),
      same(user),
    );
    expect(repository.fetchedUid, user.uid);
  });

  test('watch profile use case returns the repository stream', () {
    final user = RegisteredUser(
      uid: 'teacher-1',
      name: 'Teacher',
      email: 'teacher@example.com',
      role: 'teacher',
    );
    final repository = _FakeUserProfileRepository(user: user);

    expect(
      WatchUserProfileUseCase(repository).call(user.uid),
      same(repository.users),
    );
    expect(
      WatchUserExistsUseCase(repository).call(user.uid),
      same(repository.exists),
    );
  });

  test('update profile image use case forwards uid and file', () async {
    final imageFile = File('profile.jpg');
    final repository = _FakeUserProfileRepository();

    final result = await UpdateProfileImageUseCase(
      repository,
    ).call(uid: 'teacher-1', imageFile: imageFile);

    expect(result, 'data:image/jpeg;base64,compressed');
    expect(repository.updatedUid, 'teacher-1');
    expect(repository.updatedImage, same(imageFile));
  });
}

class _FakeUserProfileRepository implements UserProfileRepository {
  _FakeUserProfileRepository({this.user});

  final RegisteredUser? user;
  final users = Stream<RegisteredUser?>.value(null);
  final exists = Stream<bool>.value(true);
  String? fetchedUid;
  String? updatedUid;
  File? updatedImage;

  @override
  Future<RegisteredUser?> fetchUser(String uid) async {
    fetchedUid = uid;
    return user;
  }

  @override
  Stream<RegisteredUser?> watchUser(String uid) => users;

  @override
  Stream<bool> watchUserExists(String uid) => exists;

  @override
  Future<String> updateProfileImage({
    required String uid,
    required File imageFile,
  }) async {
    updatedUid = uid;
    updatedImage = imageFile;
    return 'data:image/jpeg;base64,compressed';
  }
}
