/// أدوات أسماء المجموعات اللي بتتخزن كوبي على مستند الطالب.
///
/// ولي الأمر اللي بيتابع طالب بكود الطالب مش مسموح له يقرا مستندات
/// المجموعات، فاسم المجموعة لازم يكون موجود على مستند الطالب نفسه.
/// المنطق هنا مفصول عن Firestore عشان يتاختبر لوحده.
library;

/// بيبني خريطة «معرّف المجموعة → اسمها» للمجموعات المطلوبة بس.
///
/// [groupIds] المجموعات اللي الطالب فيها فعلاً، و[namesById] أي أسماء
/// متاحة. المجموعة اللي ملهاش اسم بتتخطى، والمسافات الزايدة بتتشال.
Map<String, String> groupNamesFor({
  required List<String> groupIds,
  required Map<String, String> namesById,
}) {
  final result = <String, String>{};
  for (final groupId in groupIds) {
    final name = namesById[groupId]?.trim();
    if (name != null && name.isNotEmpty) result[groupId] = name;
  }
  return result;
}

/// أسماء المجموعات اللي بتتعرض لولي الأمر في شاشة متابعة الطالب،
/// بترتيب `groupIds` ومن غير تكرار.
///
/// المجموعة اللي اسمها مش متخزن بتتخطى بدل ما تظهر فاضية.
List<String> followerGroupLabels(Map<String, dynamic>? student) {
  if (student == null) return const <String>[];
  final rawNames = student['groupNames'];
  if (rawNames is! Map) return const <String>[];

  final labels = <String>[];
  void add(Object? value) {
    if (value is! String) return;
    final name = value.trim();
    if (name.isEmpty || labels.contains(name)) return;
    labels.add(name);
  }

  final groupIds =
      (student['groupIds'] as List?)?.whereType<String>() ?? const <String>[];
  if (groupIds.isEmpty) {
    rawNames.forEach((_, value) => add(value));
  } else {
    for (final groupId in groupIds) {
      add(rawNames[groupId]);
    }
  }
  return List<String>.unmodifiable(labels);
}
