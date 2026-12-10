/// منطق "تحديد الكل" في قائمة سجلات الطالب، مفصول عن الواجهة عشان
/// يتاختبر من غير Firestore.
///
/// القاعدة: التحديد بيشتغل على السجلات المعروضة على الشاشة بس، ومش
/// بيرجع أبدًا سجل مش معروض، حتى لو المستخدم كان محدده قبل كده.
///
/// بيرجع السجلات اللي الضغطة هتضيفها. لو رجع فاضي يبقى كل المعروض
/// محدد بالفعل، والضغطة معناها إلغاء تحديد المعروض.
List<String> idsToSelectFromLoaded({
  required List<String> loadedIds,
  required Set<String> selectedIds,
}) {
  if (loadedIds.isEmpty) return const <String>[];
  return loadedIds
      .where((id) => !selectedIds.contains(id))
      .toList(growable: false);
}
