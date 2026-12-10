import 'package:seba/model/activity_model_type.dart';

/// منطق "سجل النهاردة" في قائمة طلاب المجموعة، مفصول عن الواجهة عشان
/// يتاختبر من غير Firestore.
///
/// الشاشة بتقرا بس سجلات النهاردة (أو الأحدث) بدل ما تنزّل كل أنشطة
/// الطالب، والدوال دي هي اللي بتقرر من اللي اتقرا.

/// أقل تاريخ ممكن يكون "النهاردة" (سنة-شهر-يوم).
///
/// التواريخ في قاعدة البيانات مكتوبة نص ISO: بعضها بتاريخ كامل بالساعة
/// وبعضها بتاريخ لوحده. المقارنة النصية بتشتغل على الاتنين، والتاريخ
/// لوحده هو أقل حاجة ممكن تنتمي للنهاردة، والفلترة النهائية بتحصل في
/// الذاكرة بـ [isSameLocalDay].
String activityDateLowerBound(DateTime day) {
  final month = day.month.toString().padLeft(2, '0');
  final dayOfMonth = day.day.toString().padLeft(2, '0');
  return '${day.year}-$month-$dayOfMonth';
}

/// نفس مقارنة اليوم اللي كانت في الشاشة: تحويل للوقت المحلي ومقارنة
/// السنة والشهر واليوم.
bool isSameLocalDay(String? rawDate, DateTime day) {
  if (rawDate == null) return false;
  final parsed = DateTime.tryParse(rawDate)?.toLocal();
  if (parsed == null) return false;
  return parsed.year == day.year &&
      parsed.month == day.month &&
      parsed.day == day.day;
}

/// سجل حضور النهاردة للطالب في مجموعة معيّنة.
/// null = مفيش سجل حضور النهاردة، وإلا حاضر (true) أو غايب (false).
/// ده اللي إحصائيات الهيدر بتستخدمه: بتحسب الحضور والغياب بس.
bool? todayAttendanceRecord({
  required Iterable<Map<String, dynamic>> docs,
  required String groupId,
  required DateTime today,
}) {
  for (final data in docs) {
    if (data['groupId'] != groupId) continue;
    if (data['type'] != ActivityType.attendance.name) continue;
    if (!isSameLocalDay(data['date']?.toString(), today)) continue;
    return data['attendancePresent'] == true;
  }
  return null;
}

/// القرار اللي كارت الطالب بيعرضه:
/// null = مفيش أي سجل النهاردة (فبيظهر زرار حاضر/غائب)،
/// true = حاضر، false = غايب.
///
/// لو فيه أي نشاط النهاردة (امتحان مثلًا) ومفيش سجل حضور، الكارت
/// بيعرض حاضر، وده نفس سلوك الشاشة قبل التغيير.
bool? todayAttendanceState({
  required Iterable<Map<String, dynamic>> docs,
  required String groupId,
  required DateTime today,
}) {
  final hasAnyToday = docs.any(
    (data) =>
        data['groupId'] == groupId &&
        isSameLocalDay(data['date']?.toString(), today),
  );
  if (!hasAnyToday) return null;
  return todayAttendanceRecord(docs: docs, groupId: groupId, today: today) ??
      true;
}
