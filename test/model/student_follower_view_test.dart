import 'package:flutter_test/flutter_test.dart';
import 'package:seba/model/student_model.dart';

void main() {
  group('StudentModel.followerView', () {
    test('carries only the fields the follow screen needs', () {
      final view = StudentModel(
        id: 's1',
        name: 'أحمد',
        groupIds: const ['g1'],
        groupNames: const {'g1': 'مجموعة أ'},
        teacherName: 'أ. محمد',
      ).followerView();

      expect(view.keys.toSet(), {'name', 'groupIds', 'groupNames', 'teacherName'});
      expect(view['name'], 'أحمد');
      expect(view['groupIds'], ['g1']);
      expect(view['groupNames'], {'g1': 'مجموعة أ'});
      expect(view['teacherName'], 'أ. محمد');
    });

    test('never carries the code or the parent contact details', () {
      final view = StudentModel(
        id: 's1',
        name: 'أحمد',
        studentCode: 'ABCD1234',
        parentName: 'ولي الأمر',
        parentRelation: 'أب',
        phone: '01000000000',
        conectWithPhone: true,
        conectWithWhatsApp: true,
      ).followerView();

      for (final key in [
        'id',
        'studentCode',
        'parentName',
        'parentRelation',
        'phone',
        'conectWithPhone',
        'conectWithWhatsApp',
      ]) {
        expect(view.containsKey(key), isFalse, reason: key);
      }
    });

    test('leaves teacherName out when it is not set', () {
      final view = StudentModel(id: 's1', name: 'أحمد').followerView();

      expect(view.containsKey('teacherName'), isFalse);
      expect(view['groupNames'], isEmpty);
    });
  });
}
