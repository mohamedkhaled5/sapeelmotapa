/// نتيجة اختيار حساب Google.
///
/// [profileExists] بتقول هل الحساب ده ليه مستند في users ولا لأ، وده اللي
/// بيحدد هل المستخدم محتاج يختار دوره ولا بيدخل على طول.
class GoogleSignInOutcome {
  const GoogleSignInOutcome({required this.uid, required this.profileExists});

  final String uid;
  final bool profileExists;
}
