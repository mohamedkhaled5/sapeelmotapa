import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:seba/model/student_model.dart';

class GroupQrPdfBuilder {
  static const _cardsPerPage = 24;
  static const _cardSize = 40 * PdfPageFormat.mm;
  static const _cardSpacing = 2 * PdfPageFormat.mm;

  static Future<Uint8List> build({
    required String groupName,
    required String groupLabel,
    required List<StudentModel> students,
  }) async {
    final fontData = await rootBundle.load(
      'assets/fonts/Cairo/static/Cairo-Regular.ttf',
    );
    final font = pw.Font.ttf(fontData);
    final boldFontData = await rootBundle.load(
      'assets/fonts/Cairo/static/Cairo-Bold.ttf',
    );
    final boldFont = pw.Font.ttf(boldFontData);
    final document = pw.Document();

    for (var start = 0; start < students.length; start += _cardsPerPage) {
      final pageStudents = students.skip(start).take(_cardsPerPage);
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(
            18 * PdfPageFormat.mm,
            20 * PdfPageFormat.mm,
            18 * PdfPageFormat.mm,
            5 * PdfPageFormat.mm,
          ),
          theme: pw.ThemeData.withFont(base: font, bold: boldFont),
          textDirection: pw.TextDirection.rtl,
          build: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.SizedBox(
                height: 10 * PdfPageFormat.mm,
                child: pw.Column(
                  mainAxisAlignment: pw.MainAxisAlignment.center,
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      groupLabel,
                      maxLines: 1,
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 10,
                        color: PdfColors.blueGrey900,
                      ),
                    ),
                    pw.Text(
                      groupName,
                      maxLines: 1,
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        font: font,
                        fontSize: 7,
                        color: PdfColors.blueGrey700,
                      ),
                    ),
                  ],
                ),
              ),
              pw.Wrap(
                spacing: _cardSpacing,
                runSpacing: _cardSpacing,
                children: [
                  for (final student in pageStudents)
                    _buildCard(student, font: font, boldFont: boldFont),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return document.save();
  }

  static pw.Widget _buildCard(
    StudentModel student, {
    required pw.Font font,
    required pw.Font boldFont,
  }) {
    final studentId = student.id;
    if (studentId == null || studentId.isEmpty) {
      throw StateError('لا يمكن إنشاء QR لطالب بدون معرّف');
    }

    return pw.Container(
      width: _cardSize,
      height: _cardSize,
      padding: const pw.EdgeInsets.all(2 * PdfPageFormat.mm),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.black, width: 0.5),
      ),
      child: pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          pw.BarcodeWidget(
            barcode: pw.Barcode.qrCode(),
            data: 'SAPEEL-STUDENT:$studentId',
            width: 26 * PdfPageFormat.mm,
            height: 26 * PdfPageFormat.mm,
            drawText: false,
          ),
          pw.SizedBox(height: 1 * PdfPageFormat.mm),
          pw.SizedBox(
            height: 7 * PdfPageFormat.mm,
            child: pw.Center(
              child: pw.FittedBox(
                child: pw.Text(
                  student.name?.trim().isNotEmpty == true
                      ? student.name!.trim()
                      : 'طالب',
                  maxLines: 1,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(font: boldFont, fontSize: 8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
