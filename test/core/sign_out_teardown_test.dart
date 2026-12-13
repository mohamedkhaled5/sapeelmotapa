// نوع الخطأ اللي بيتجاهل وقت تسجيل الخروج.
//
// الدالة بتخص نوع الخطأ بس: المستدعي (main) بيستخدمها جوه لحظة الخروج
// الصريحة فقط (SessionTeardown.inProgress)، فأي خطأ بره اللحظة دي بيفضل
// ظاهر زي ما هو.

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seba/core/sign_out_teardown.dart';

void main() {
  FirebaseException firestoreError(String code) => FirebaseException(
    plugin: 'cloud_firestore',
    code: code,
    message: 'Missing or insufficient permissions.',
  );

  test('permission-denied من Firestore هو أثر تفكيك', () {
    expect(isSignOutTeardownError(firestoreError('permission-denied')), isTrue);
  });

  test('unauthenticated هو أثر تفكيك', () {
    expect(isSignOutTeardownError(firestoreError('unauthenticated')), isTrue);
  });

  test('أي كود تاني ما بيتجاهلش', () {
    expect(isSignOutTeardownError(firestoreError('unavailable')), isFalse);
    expect(isSignOutTeardownError(firestoreError('not-found')), isFalse);
  });

  test('أي خطأ مش من Firebase ما بيتجاهلش', () {
    expect(isSignOutTeardownError(StateError('boom')), isFalse);
    expect(isSignOutTeardownError('نص'), isFalse);
  });
}
