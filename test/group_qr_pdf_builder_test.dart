import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:seba/model/student_model.dart';
import 'package:seba/screens/student/qr/group_qr_pdf_builder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('creates one PDF page for up to 24 students', () async {
    final bytes = await GroupQrPdfBuilder.build(
      groupName: 'المجموعة الأولى',
      groupLabel: 'القرآن الكريم - المجموعة الأولى',
      students: List.generate(
        3,
        (index) => StudentModel(id: 'student-$index', name: 'طالب $index'),
      ),
    );

    expect(_pageCount(bytes), 1);
  });

  test('starts a new PDF page after 24 student cards', () async {
    final bytes = await GroupQrPdfBuilder.build(
      groupName: 'المجموعة الأولى',
      groupLabel: 'القرآن الكريم - المجموعة الأولى',
      students: List.generate(
        30,
        (index) => StudentModel(id: 'student-$index', name: 'طالب $index'),
      ),
    );

    expect(_pageCount(bytes), 2);
  });
}

int _pageCount(List<int> bytes) {
  final pdfText = latin1.decode(bytes);
  final match = RegExp(r'/Type/Pages/[^>]*?/Count (\d+)').firstMatch(pdfText);
  return int.parse(match!.group(1)!);
}
