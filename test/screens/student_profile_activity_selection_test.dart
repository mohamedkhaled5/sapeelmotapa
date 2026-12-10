import 'package:flutter_test/flutter_test.dart';
import 'package:seba/screens/student/student_profile/activity_selection.dart';

void main() {
  group('idsToSelectFromLoaded', () {
    test('بيرجع السجلات المعروضة اللي مش محددة بس', () {
      expect(
        idsToSelectFromLoaded(loadedIds: ['a', 'b', 'c'], selectedIds: {'b'}),
        ['a', 'c'],
      );
    });

    test('لو كل المعروض محدد بالفعل بيرجع فاضي، والضغطة تبقى إلغاء', () {
      expect(
        idsToSelectFromLoaded(loadedIds: ['a', 'b'], selectedIds: {'a', 'b'}),
        isEmpty,
      );
    });

    test('مش بيرجع أي سجل مش معروض حتى لو كان محدد قبل كده', () {
      final result = idsToSelectFromLoaded(
        loadedIds: ['a'],
        selectedIds: {'من_مجموعة_تانية', 'b'},
      );
      expect(result, ['a']);
    });

    test('تحديد قديم من مجموعة تانية مابيتلغيش، المعروض بيتضاف عليه', () {
      expect(
        idsToSelectFromLoaded(loadedIds: ['a', 'b'], selectedIds: {'x'}),
        ['a', 'b'],
      );
    });

    test('قائمة المعروض الفاضية بترجع فاضي', () {
      expect(
        idsToSelectFromLoaded(loadedIds: const [], selectedIds: {'a'}),
        isEmpty,
      );
    });
  });
}
