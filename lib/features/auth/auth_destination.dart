/// إيه اللي المفروض يتعرض للمستخدم بعد ما حساب Firebase يتأكد إنه مسجل
/// دخول. القرار هنا مفصول عن الشاشات عشان يتاختبر لوحده.
enum AccountDocDestination {
  /// مستند الحساب موجود: الشاشة بتكمل بالدور اللي فيه، ومفيش أي سؤال
  /// عن الدور ومفيش أي تغيير في الدور المتخزن.
  ready,

  /// حساب Google جديد لسه مالوش مستند: يختار دوره ويأكده الأول، وبعدها
  /// بس يتعمل المستند.
  roleSetup,

  /// مستند ناقص لحساب مش جوجل (تسجيل بالإيميل): الحالة دي مش بتتصلح من
  /// الشاشة دي، فبنعرض رسالة الخروج وإعادة المحاولة زي الأول.
  brokenAccount,
}

AccountDocDestination accountDocDestination({
  required bool profileExists,
  required bool isGoogleUser,
}) {
  if (profileExists) return AccountDocDestination.ready;
  return isGoogleUser
      ? AccountDocDestination.roleSetup
      : AccountDocDestination.brokenAccount;
}
