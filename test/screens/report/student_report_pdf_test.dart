// تقرير الطالب PDF.
//
// الاختبارات دي بتغطي الشكل اللي كان بيكسر التقرير على الجهاز:
// PdfTooBigPageException لما قسم المجموعة يبقى أطول من صفحة، لأن القسم
// كان Column واحدة و MultiPage ما بتعرفش تقسمها. النتيجة كانت استثناء
// و شاشة طباعة بتفضل معلّقة.

import 'package:flutter_test/flutter_test.dart';
import 'package:seba/model/group_model.dart';
import 'package:seba/model/student_model.dart';
import 'package:seba/screens/report/student_report_data.dart';
import 'package:seba/screens/report/student_report_pdf_builder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  StudentReportData buildData({
    int attendanceCount = 10,
    int noteLength = 0,
    int examCount = 1,
    String? studentName = 'أحمد محمد',
    String? subject = 'رياضيات',
    String? grade = 'الصف الثالث',
  }) {
    return StudentReportData(
      student: StudentModel(
        id: 's1',
        name: studentName,
        groupIds: const ['g1'],
        parentName: 'محمد',
        parentRelation: 'أب',
        phone: '01000000000',
      ),
      generatedAt: DateTime(2026, 12, 18),
      groupSections: [
        GroupReportSection(
          group: GroupModel(
            id: 'g1',
            name: 'مجموعة',
            subject: subject,
            grade: grade,
          ),
          attendanceRecords: List.generate(
            attendanceCount,
            (i) => AttendanceRecord(
              date: DateTime(2026, 1, 1).add(Duration(days: i)),
              isPresent: i.isEven,
              note: noteLength == 0 ? null : 'ملاحظة ' * (noteLength ~/ 8),
              studentRating: (i % 10 + 1).toDouble(),
            ),
          ),
          examRecords: List.generate(
            examCount,
            (i) => ExamRecord(
              date: DateTime(2026, 1, 1).add(Duration(days: i)),
              examName: 'امتحان ${i + 1}',
              isPresent: true,
              currentDegree: 15,
              maxDegree: 20,
            ),
          ),
        ),
      ],
    );
  }

  Future<int> buildAndSave(StudentReportData data) async {
    final doc = await StudentReportPdfBuilder.build(data);
    final bytes = await doc.save().timeout(const Duration(seconds: 30));
    expect(bytes.length, greaterThan(1000));
    return doc.document.pdfPageList.pages.length;
  }

  testWidgets('تقرير عادي بيتبني', (tester) async {
    expect(await buildAndSave(buildData()), greaterThanOrEqualTo(1));
  });

  testWidgets('حضور كتير بيكمّل صفحات بدل ما يرمي', (tester) async {
    // ٦٠ سجل حضور كانوا بيرموا PdfTooBigPageException قبل الإصلاح.
    expect(
      await buildAndSave(buildData(attendanceCount: 60)),
      greaterThanOrEqualTo(2),
    );
  });

  testWidgets('ملاحظة طويلة في خلية ما بتكسرش الصفحة', (tester) async {
    expect(await buildAndSave(buildData(noteLength: 400)), greaterThanOrEqualTo(1));
  });

  testWidgets('امتحانات كتير بتتقسم على صفحات', (tester) async {
    expect(
      await buildAndSave(buildData(examCount: 40)),
      greaterThanOrEqualTo(2),
    );
  });

  testWidgets('طالب من غير اسم ومجموعة من غير مادة', (tester) async {
    expect(
      await buildAndSave(
        buildData(studentName: null, subject: null, grade: null),
      ),
      greaterThanOrEqualTo(1),
    );
  });
}
