import 'package:flutter_test/flutter_test.dart';
import 'package:seba/core/time_utils.dart';

void main() {
  group('TimeUtils.parseToMinutes', () {
    test('بيقرا صيغة 12 ساعة', () {
      expect(TimeUtils.parseToMinutes('10:00 AM'), 600);
      expect(TimeUtils.parseToMinutes('2:30 PM'), 870);
      expect(TimeUtils.parseToMinutes('12:00 AM'), 0);
      expect(TimeUtils.parseToMinutes('12:15 PM'), 735);
    });

    test('بيقرا صيغة 24 ساعة اللي بتتخزن لما الهاتف على نظام 24 ساعة', () {
      expect(TimeUtils.parseToMinutes('22:00'), 1320);
      expect(TimeUtils.parseToMinutes('00:00'), 0);
      expect(TimeUtils.parseToMinutes('7:05'), 425);
    });

    test('بيقرا ص و م العربي', () {
      expect(TimeUtils.parseToMinutes('10:00 ص'), 600);
      expect(TimeUtils.parseToMinutes('2:30 م'), 870);
    });

    test('بيقرا الأرقام العربية-الهندية', () {
      expect(TimeUtils.parseToMinutes('١٠:٠٠ ص'), 600);
      expect(TimeUtils.parseToMinutes('٢٢:٠٠'), 1320);
    });

    test('بيرجع null بدل ما يرمي استثناء على نص مش مفهوم', () {
      expect(TimeUtils.parseToMinutes(null), isNull);
      expect(TimeUtils.parseToMinutes(''), isNull);
      expect(TimeUtils.parseToMinutes('   '), isNull);
      expect(TimeUtils.parseToMinutes('بعد المغرب'), isNull);
      expect(TimeUtils.parseToMinutes('25:00'), isNull);
      expect(TimeUtils.parseToMinutes('10:75'), isNull);
    });
  });

  group('TimeUtils.formatMinutes', () {
    test('بيرجع نفس الصيغة اللي الشاشات بتعرضها', () {
      expect(TimeUtils.formatMinutes(0), '12:00 AM');
      expect(TimeUtils.formatMinutes(600), '10:00 AM');
      expect(TimeUtils.formatMinutes(735), '12:15 PM');
      expect(TimeUtils.formatMinutes(1320), '10:00 PM');
    });
  });
}
