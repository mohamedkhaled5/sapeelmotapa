// فلتر أخطاء الصلاحية اللي بتوصل بعد تسجيل الخروج.
//
// الحالة اللي في اللوج: المستخدم بيسجّل خروج، ستريمات Firestore اللي كانت
// مفتوحة بتتقفل بعد ما بيانات الاعتماد تتمسح، والسيرفر بيرفضها. الخطأ
// بيوصل للـ zone من غير مستمع فيطبع كـ Unhandled Exception.
//
// المطلوب إنه يتجاهل في الحالة دي بس، وأي خطأ في جلسة شغالة يفضل ظاهر.

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seba/core/sign_out_teardown.dart';

void main() {
  FirebaseException firestoreError(String code) => FirebaseException(
    plugin: 'cloud_firestore',
    code: code,
    message: 'Missing or insufficient permissions.',
  );

  test('خطأ صلاحية بعد الخروج بيتجاهل', () {
    expect(
      isSignOutTeardownError(
        firestoreError('permission-denied'),
        sessionAlive: false,
      ),
      isTrue,
    );
  });

  test('خطأ unauthenticated بعد الخروج بيتجاهل', () {
    expect(
      isSignOutTeardownError(
        firestoreError('unauthenticated'),
        sessionAlive: false,
      ),
      isTrue,
    );
  });

  test('نفس الخطأ في جلسة شغالة ما بيتجاهلش', () {
    expect(
      isSignOutTeardownError(
        firestoreError('permission-denied'),
        sessionAlive: true,
      ),
      isFalse,
    );
  });

  test('خطأ تاني بعد الخروج ما بيتجاهلش', () {
    expect(
      isSignOutTeardownError(firestoreError('unavailable'), sessionAlive: false),
      isFalse,
    );
    expect(
      isSignOutTeardownError(StateError('boom'), sessionAlive: false),
      isFalse,
    );
  });
}
