import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:seba/model/student_model.dart';

class GroupQrPdfBuilder {
  static const _cardsPerPage = 9;
  static const _cardWidth = 85.6 * PdfPageFormat.mm;
  static const _cardHeight = 54 * PdfPageFormat.mm;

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
      try { logo = pw.MemoryImage(base64Decode(teacherLogo.split(',').last)); } catch (_) {}
    }

    for (var start = 0; start < students.length; start += _cardsPerPage) {
      final pageStudents = students.skip(start).take(_cardsPerPage).toList();
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(8 * PdfPageFormat.mm),
          theme: pw.ThemeData.withFont(base: font, bold: boldFont),
          textDirection: pw.TextDirection.rtl,
          build: (context) => pw.Column(
            children: [
              for (var row = 0; row < 3; row++) ...[
                if (row > 0) pw.SizedBox(height: 5 * PdfPageFormat.mm),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    for (var col = 0; col < 3; col++)
                      _buildCard(
                        row * 3 + col < pageStudents.length ? pageStudents[row * 3 + col] : null,
                        groupLabel: groupLabel,
                        logo: logo,
                        font: font,
                        boldFont: boldFont,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      );
    }

    return document.save();
  }

  static pw.Widget _buildCard(
    StudentModel? student, {
    required String groupLabel,
    required pw.ImageProvider? logo,
    required pw.Font font,
    required pw.Font boldFont,
  }) {
    if (student == null) return pw.SizedBox(width: _cardWidth, height: _cardHeight);
    final studentId = student.id;
    if (studentId == null || studentId.isEmpty) {
      throw StateError('لا يمكن إنشاء QR لطالب بدون معرّف');
    }

    return pw.Container(
      width: _cardWidth,
      height: _cardHeight,
      padding: const pw.EdgeInsets.all(3 * PdfPageFormat.mm),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.black, width: 0.5),
      ),
      child: pw.Column(children: [
        pw.Expanded(child: pw.Row(children: [
          pw.Expanded(child: pw.Center(child: logo == null
            ? pw.SizedBox()
            : pw.Image(logo, fit: pw.BoxFit.contain))),
          pw.SizedBox(width: 5 * PdfPageFormat.mm),
          pw.Expanded(child: pw.Center(child: pw.BarcodeWidget(
            barcode: pw.Barcode.qrCode(),
            data: 'SAPEEL-STUDENT:$studentId',
            width: 36 * PdfPageFormat.mm,
            height: 36 * PdfPageFormat.mm,
            drawText: false,
          ))),
        ])),
        pw.Text(student.name?.trim().isNotEmpty == true ? student.name!.trim() : 'طالب', maxLines: 1, style: pw.TextStyle(font: boldFont, fontSize: 10)),
        pw.Text(groupLabel, maxLines: 1, style: pw.TextStyle(font: font, fontSize: 8)),
      ]),
    );
  }
}
