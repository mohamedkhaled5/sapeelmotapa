import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:seba/model/student_model.dart';
import 'package:seba/screens/student/qr/group_qr_pdf_builder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('keeps 22 student cards on one A4 page', () async {
    final bytes = await GroupQrPdfBuilder.build(
      // groupName: 'المجموعة الأولى',
      groupLabel: 'القرآن الكريم - المجموعة الأولى',
      students: _students(22),
    );

    expect(_pageCount(bytes), 1);
  });

  test('fits 24 cards on one page and starts a new page for card 25', () async {
    final onePageBytes = await GroupQrPdfBuilder.build(
      // groupName: 'المجموعة الأولى',
      groupLabel: 'القرآن الكريم - المجموعة الأولى',
      students: _students(24),
    );
    final bytes = await GroupQrPdfBuilder.build(
      // groupName: 'المجموعة الأولى',
      groupLabel: 'القرآن الكريم - المجموعة الأولى',
      students: _students(30),
    );

    expect(_pageCount(onePageBytes), 1);
    expect(_pageCount(bytes), 2);
  });
}

List<StudentModel> _students(int count) => List.generate(
  count,
  (index) => StudentModel(id: 'student-$index', name: 'طالب $index'),
);

int _pageCount(List<int> bytes) {
  final pdfText = latin1.decode(bytes);
  final match = RegExp(r'/Type/Pages/[^>]*?/Count (\d+)').firstMatch(pdfText);
  return int.parse(match!.group(1)!);
}
