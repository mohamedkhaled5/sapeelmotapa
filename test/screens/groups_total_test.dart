import 'package:flutter_test/flutter_test.dart';
import 'package:seba/screens/home/group_screens/groups_total.dart';

void main() {
  group('groupsTotalForHeader', () {
    test('لما الصفحة مش مليانة العدد الحقيقي هو المحمّل', () {
      expect(groupsTotalForHeader(loaded: 7, pageSize: 40), 7);
    });

    test('لما الصفحة مليانة بنعرض عدّاد Firestore', () {
      expect(
        groupsTotalForHeader(loaded: 40, pageSize: 40, aggregateCount: 57),
        57,
      );
    });

    test('لو العدّاد فشل بنرجع للمحمّل بدل رقم غلط', () {
      expect(groupsTotalForHeader(loaded: 40, pageSize: 40), 40);
    });

    test('المحمّل أقل من الحد بيكسب حتى لو العدّاد رجع رقم أكبر', () {
      expect(
        groupsTotalForHeader(loaded: 5, pageSize: 40, aggregateCount: 57),
        5,
      );
    });
  });
}
