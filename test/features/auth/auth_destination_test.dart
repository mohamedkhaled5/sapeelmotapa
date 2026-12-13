// التوجيه بعد ما حساب Firebase يتأكد إنه مسجل دخول.
//
// الحالة اللي اتسببت في المشكلة: حساب موجود كان بيسأله عن دوره من جديد.
// الاختبارات دي بتثبت إن الحساب الموجود بيدخل على طول، وإن شاشة اختيار
// الدور للحساب الجديد بجوجل بس.

import 'package:flutter_test/flutter_test.dart';
import 'package:seba/features/auth/auth_destination.dart';

void main() {
  test('حساب جوجل موجود بيدخل على طول من غير سؤال عن الدور', () {
    expect(
      accountDocDestination(profileExists: true, isGoogleUser: true),
      AccountDocDestination.ready,
    );
  });

  test('حساب جوجل جديد بيختار دوره ويأكده الأول', () {
    expect(
      accountDocDestination(profileExists: false, isGoogleUser: true),
      AccountDocDestination.roleSetup,
    );
  });

  test('حساب إيميل موجود بيدخل على طول', () {
    expect(
      accountDocDestination(profileExists: true, isGoogleUser: false),
      AccountDocDestination.ready,
    );
  });

  test('حساب إيميل من غير مستند بيعرض رسالة الخروج وإعادة المحاولة', () {
    expect(
      accountDocDestination(profileExists: false, isGoogleUser: false),
      AccountDocDestination.brokenAccount,
    );
  });
}
