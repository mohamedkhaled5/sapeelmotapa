import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:seba/model/student_model.dart';

class GroupQrPdfBuilder {
  // 24 كارت على صفحة A4 واحدة: 4 أعمدة × 6 صفوف، كارت 40 مم + 2 مم فراغ.
  static const _cardsPerPage = 24;
  static const _cardSize = 40 * PdfPageFormat.mm;
  static const _cardSpacing = 2 * PdfPageFormat.mm;

  static Future<Uint8List> build({
    required String groupLabel,
    required List<StudentModel> students,
    String? teacherLogo,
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
    pw.ImageProvider? logo;
    if (teacherLogo != null && teacherLogo.startsWith('data:image')) {
      try {
        logo = pw.MemoryImage(base64Decode(teacherLogo.split(',').last));
      } catch (_) {}
    }

    for (var start = 0; start < students.length; start += _cardsPerPage) {
      final pageStudents = students.skip(start).take(_cardsPerPage);
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(
            18 * PdfPageFormat.mm,
            15 * PdfPageFormat.mm,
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
                child: pw.Row(
                  children: [
                    if (logo != null) ...[
                      pw.SizedBox(
                        width: 8 * PdfPageFormat.mm,
                        height: 8 * PdfPageFormat.mm,
                        child: pw.Image(logo, fit: pw.BoxFit.contain),
                      ),
                      pw.SizedBox(width: 3 * PdfPageFormat.mm),
                    ],
                    pw.Expanded(
                      child: pw.Text(
                        groupLabel,
                        maxLines: 1,
                        textAlign: pw.TextAlign.right,
                        style: pw.TextStyle(
                          font: boldFont,
                          fontSize: 10,
                          color: PdfColors.blueGrey900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 2 * PdfPageFormat.mm),
              pw.Wrap(
                spacing: _cardSpacing,
                runSpacing: _cardSpacing,
                children: [
                  for (final student in pageStudents)
                    _buildCard(
                      student,
                      groupLabel: groupLabel,
                      logo: logo,
                      font: font,
                      boldFont: boldFont,
                    ),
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
    required String groupLabel,
    required pw.ImageProvider? logo,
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
            width: 24 * PdfPageFormat.mm,
            height: 24 * PdfPageFormat.mm,
            drawText: false,
          ),
          pw.SizedBox(height: 1 * PdfPageFormat.mm),
          pw.SizedBox(
            height: 7 * PdfPageFormat.mm,
            child: pw.Row(
              children: [
                if (logo != null) ...[
                  pw.SizedBox(
                    width: 6 * PdfPageFormat.mm,
                    height: 6 * PdfPageFormat.mm,
                    child: pw.Image(logo, fit: pw.BoxFit.contain),
                  ),
                  pw.SizedBox(width: 1.5 * PdfPageFormat.mm),
                ],
                pw.Expanded(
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
