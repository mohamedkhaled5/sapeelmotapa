import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:seba/features/auth/domain/entities/registered_user.dart';
import 'package:seba/features/auth/domain/repositories/user_profile_repository.dart';

class FirebaseUserProfileRepository implements UserProfileRepository {
  FirebaseUserProfileRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  @override
  Future<RegisteredUser?> fetchUser(String uid) async {
    final document = await _users.doc(uid).get();
    if (!document.exists) return null;

    final user = _mapUser(document);

    if (user.role == 'assistant' && user.teacherId != null) {
      final teacherDocument = await _users.doc(user.teacherId).get();
      if (teacherDocument.exists) {
        // الحقل اللي بيتكتب فعلاً هو subscription.endDate (شوف
        // subscription_repository.dart)، مش subscriptionEnd.
        final subscription = teacherDocument.data()?['subscription'];
        final subscriptionEnd = subscription is Map<String, dynamic>
            ? (subscription['endDate'] as Timestamp?)?.toDate()
            : null;
        if (subscriptionEnd != null &&
            subscriptionEnd.isBefore(DateTime.now())) {
          throw Exception(
            'اشتراك المدرس المرتبط بك قد انتهى. يُرجى التواصل مع المدرس لتجديد الاشتراك.',
          );
        }
      }
    }

    return user;
  }

  @override
  Stream<RegisteredUser?> watchUser(String uid) {
    return _users
        .doc(uid)
        .snapshots()
        .map((document) => document.exists ? _mapUser(document) : null);
  }

  @override
  Stream<bool> watchUserExists(String uid) {
    return _users.doc(uid).snapshots().map((document) => document.exists);
  }

  RegisteredUser _mapUser(DocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data() ?? const <String, dynamic>{};
    return RegisteredUser(
      uid: document.id,
      name: data['name'] as String? ?? '',
      email: data['email'] as String? ?? '',
      role: data['role'] as String? ?? 'teacher',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      inviteCode: data['inviteCode'] as String?,
      teacherId: data['teacherId'] as String?,
      status: data['status'] as String?,
      permissions: Map<String, bool>.from(data['permissions'] ?? const {}),
    );
  }

  @override
  Future<String> updateProfileImage({
    required String uid,
    required File imageFile,
  }) async {
    final compressedBytes = await FlutterImageCompress.compressWithFile(
      imageFile.absolute.path,
      minWidth: 200,
      minHeight: 200,
      quality: 50,
    );

    if (compressedBytes == null) {
      throw Exception('فشل في ضغط الصورة');
    }

    final base64Image =
        'data:image/jpeg;base64,${base64Encode(compressedBytes)}';
    await _users.doc(uid).update({'photoUrl': base64Image});
    return base64Image;
  }
}
