import 'package:seba/core/time_utils.dart';

class ClassReminderSchedule {
  ClassReminderSchedule._();

  static const Map<String, int> weekdays = {
    'الاثنين': DateTime.monday,
    'الثلاثاء': DateTime.tuesday,
    'الأربعاء': DateTime.wednesday,
    'الخميس': DateTime.thursday,
    'الجمعة': DateTime.friday,
    'السبت': DateTime.saturday,
    'الأحد': DateTime.sunday,
  };

  static DateTime? nextReminderDate({
    required DateTime now,
    required int classWeekday,
    required String? startTime,
    required int reminderMinutes,
  }) {
    final startMinutes = TimeUtils.parseToMinutes(startTime);
    if (classWeekday < DateTime.monday ||
        classWeekday > DateTime.sunday ||
        startMinutes == null) {
      return null;
    }

    final daysUntilClass =
        (classWeekday - now.weekday + DateTime.daysPerWeek) %
        DateTime.daysPerWeek;
    var classDate = DateTime(
      now.year,
      now.month,
      now.day + daysUntilClass,
      startMinutes ~/ 60,
      startMinutes % 60,
    );
    var reminderDate = classDate.subtract(Duration(minutes: reminderMinutes));

    if (!reminderDate.isAfter(now)) {
      classDate = classDate.add(const Duration(days: DateTime.daysPerWeek));
      reminderDate = classDate.subtract(Duration(minutes: reminderMinutes));
    }

    return reminderDate;
  }

  static int notificationId(String groupId, int weekday) {
    var hash = 0x811c9dc5;
    for (final codeUnit in '$groupId:$weekday'.codeUnits) {
      hash = ((hash ^ codeUnit) * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }
}
