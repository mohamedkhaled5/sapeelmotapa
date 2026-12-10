import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:seba/features/auth/firestore_path.dart';

/// بيجيب أسماء المجموعات لمعرّفات محددة بقراءة واحدة.
///
/// `whereIn` بيقبل 30 قيمة كحد أقصى، والطالب عمليًا مش بيكون في أكتر
/// من كام مجموعة، فقراءة واحدة كافية. النتيجة بتتخزن كوبي على مستند
/// الطالب عشان المتابع يقراها من غير صلاحية على مستندات المجموعات.
Future<Map<String, String>> fetchGroupNamesByIds(List<String> groupIds) async {
  if (groupIds.isEmpty) return const <String, String>{};

  final snapshot = await FirestorePaths.groups
      .where(FieldPath.documentId, whereIn: groupIds)
      .get();

  final names = <String, String>{};
  for (final doc in snapshot.docs) {
    final name = doc.data()['name'];
    if (name is String && name.trim().isNotEmpty) {
      names[doc.id] = name.trim();
    }
  }
  return names;
}
