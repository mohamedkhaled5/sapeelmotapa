import 'package:flutter_test/flutter_test.dart';
import 'package:seba/features/notifications/class_reminder_schedule.dart';

void main() {
  group('ClassReminderSchedule.nextReminderDate', () {
    test('calculates the reminder on the same day', () {
      final reminder = ClassReminderSchedule.nextReminderDate(
        now: DateTime(2026, 11, 9, 10),
        classWeekday: DateTime.monday,
        startTime: '11:00 AM',
        reminderMinutes: 30,
      );

      expect(reminder, DateTime(2026, 11, 9, 10, 30));
    });

    test('moves the reminder to the previous day when needed', () {
      final reminder = ClassReminderSchedule.nextReminderDate(
        now: DateTime(2026, 11, 8, 12),
        classWeekday: DateTime.monday,
        startTime: '12:15 AM',
        reminderMinutes: 30,
      );

      expect(reminder, DateTime(2026, 11, 8, 23, 45));
    });

    test('uses the following week if the reminder time has passed', () {
      final reminder = ClassReminderSchedule.nextReminderDate(
        now: DateTime(2026, 11, 9, 10, 45),
        classWeekday: DateTime.monday,
        startTime: '11:00 AM',
        reminderMinutes: 30,
      );

      expect(reminder, DateTime(2026, 11, 16, 10, 30));
    });

    test('ignores invalid class times', () {
      expect(
        ClassReminderSchedule.nextReminderDate(
          now: DateTime(2026, 11, 9),
          classWeekday: DateTime.monday,
          startTime: 'not a time',
          reminderMinutes: 30,
        ),
        isNull,
      );
    });
  });
}
