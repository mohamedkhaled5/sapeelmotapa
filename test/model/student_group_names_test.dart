import 'package:flutter_test/flutter_test.dart';
import 'package:seba/model/student_group_names.dart';

void main() {
  group('groupNamesFor', () {
    test('keeps only the requested group ids', () {
      final names = groupNamesFor(
        groupIds: const ['g1', 'g3'],
        namesById: const {'g1': 'مجموعة أ', 'g2': 'مجموعة ب', 'g3': 'ج'},
      );

      expect(names, {'g1': 'مجموعة أ', 'g3': 'ج'});
    });

    test('trims names and skips missing or blank ones', () {
      final names = groupNamesFor(
        groupIds: const ['g1', 'g2', 'g3'],
        namesById: const {'g1': '  مجموعة أ  ', 'g2': '   '},
      );

      expect(names, {'g1': 'مجموعة أ'});
    });

    test('returns an empty map when the student has no groups', () {
      expect(
        groupNamesFor(groupIds: const [], namesById: const {'g1': 'أ'}),
        isEmpty,
      );
    });
  });

  group('followerGroupLabels', () {
    test('returns names in the order of groupIds', () {
      final labels = followerGroupLabels({
        'groupIds': const ['g2', 'g1'],
        'groupNames': const {'g1': 'أولى', 'g2': 'ثانية'},
      });

      expect(labels, ['ثانية', 'أولى']);
    });

    test('skips ids without a stored name and repeats', () {
      final labels = followerGroupLabels({
        'groupIds': const ['g1', 'g2', 'g3'],
        'groupNames': const {'g1': 'مجموعة', 'g3': 'مجموعة'},
      });

      expect(labels, ['مجموعة']);
    });

    test('returns nothing for a student with no stored names', () {
      expect(followerGroupLabels({'groupIds': const ['g1']}), isEmpty);
      expect(followerGroupLabels(null), isEmpty);
    });

    test('falls back to every stored name when groupIds is empty', () {
      final labels = followerGroupLabels({
        'groupIds': const [],
        'groupNames': const {'g1': 'أولى'},
      });

      expect(labels, ['أولى']);
    });
  });
}
