import 'package:flutter_test/flutter_test.dart';
import 'package:seba/screens/home/group_screens/student_display_screen/today_attendance.dart';

void main() {
  final today = DateTime(2026, 3, 9, 15, 30);
  final yesterday = DateTime(2026, 3, 8, 15, 30);
  const groupId = 'g1';

  Map<String, dynamic> record({
    required String type,
    required DateTime date,
    String group = groupId,
    bool? present,
  }) {
    return {
      'type': type,
      'groupId': group,
      'date': date.toIso8601String(),
      'attendancePresent': ?present,
    };
  }

  group('activityDateLowerBound', () {
    test('بيرجع التاريخ لوحده وبيكمّل الشهر واليوم بصفر', () {
      expect(activityDateLowerBound(DateTime(2026, 3, 9, 18, 4)), '2026-03-09');
      expect(activityDateLowerBound(DateTime(2026, 1, 5)), '2026-01-05');
      expect(activityDateLowerBound(DateTime(2026, 12, 31)), '2026-12-31');
    });

    test('التاريخ الكامل بتاريخ لوحده والتاريخ بالساعة بيقعدوا فوق الحد', () {
      final bound = activityDateLowerBound(today);
      expect(today.toIso8601String().compareTo(bound) >= 0, isTrue);
      expect('2026-03-09'.compareTo(bound) >= 0, isTrue);
      expect(yesterday.toIso8601String().compareTo(bound) >= 0, isFalse);
    });
  });

  group('isSameLocalDay', () {
    test('نفس اليوم بأي ساعة', () {
      expect(isSameLocalDay(today.toIso8601String(), today), isTrue);
      expect(isSameLocalDay(DateTime(2026, 3, 9).toIso8601String(), today), isTrue);
    });

    test('يوم تاني أو تاريخ مش مقروء', () {
      expect(isSameLocalDay(yesterday.toIso8601String(), today), isFalse);
      expect(isSameLocalDay(null, today), isFalse);
      expect(isSameLocalDay('مش تاريخ', today), isFalse);
    });
  });

  group('todayAttendanceRecord', () {
    test('حاضر', () {
      expect(
        todayAttendanceRecord(
          docs: [
            record(type: 'attendance', date: today, present: true),
          ],
          groupId: groupId,
          today: today,
        ),
        isTrue,
      );
    });

    test('غايب', () {
      expect(
        todayAttendanceRecord(
          docs: [
            record(type: 'attendance', date: today, present: false),
          ],
          groupId: groupId,
          today: today,
        ),
        isFalse,
      );
    });

    test('سجل مجموعة تانية أو يوم تاني أو امتحان بس مابيتحسبش', () {
      expect(
        todayAttendanceRecord(
          docs: [
            record(type: 'attendance', date: today, group: 'g2', present: true),
          ],
          groupId: groupId,
          today: today,
        ),
        isNull,
      );
      expect(
        todayAttendanceRecord(
          docs: [
            record(type: 'attendance', date: yesterday, present: true),
          ],
          groupId: groupId,
          today: today,
        ),
        isNull,
      );
      expect(
        todayAttendanceRecord(
          docs: [
            record(type: 'exam', date: today),
          ],
          groupId: groupId,
          today: today,
        ),
        isNull,
      );
    });
  });

  group('todayAttendanceState', () {
    test('مفيش أي سجل النهاردة يعني زرار حاضر/غائب', () {
      expect(
        todayAttendanceState(
          docs: [
            record(type: 'attendance', date: yesterday, present: true),
          ],
          groupId: groupId,
          today: today,
        ),
        isNull,
      );
    });

    test('امتحان النهاردة من غير سجل حضور بيظهر حاضر، زي الأول', () {
      expect(
        todayAttendanceState(
          docs: [
            record(type: 'exam', date: today),
          ],
          groupId: groupId,
          today: today,
        ),
        isTrue,
      );
    });

    test('سجل الحضور هو اللي بيحكم لو موجود', () {
      expect(
        todayAttendanceState(
          docs: [
            record(type: 'exam', date: today),
            record(type: 'attendance', date: today, present: false),
          ],
          groupId: groupId,
          today: today,
        ),
        isFalse,
      );
    });
  });
}
