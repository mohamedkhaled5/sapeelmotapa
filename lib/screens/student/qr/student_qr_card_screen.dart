import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:seba/features/auth/firestore_path.dart';
import 'package:seba/model/student_model.dart';

const _kPrimary = Color(0xFF4F46E5);
const _kPrimaryLight = Color(0xFFEEF2FF);
const _kNavy = Color(0xFF0F172A);
const _kHint = Color(0xFF64748B);
const _kPageBg = Color(0xFFF8FAFC);
const _kCardBorder = Color(0xFFE2E8F0);

class StudentQrCardScreen extends StatefulWidget {
  const StudentQrCardScreen({super.key, required this.student});

  final StudentModel student;

  @override
  State<StudentQrCardScreen> createState() => _StudentQrCardScreenState();
}

class _StudentQrCardScreenState extends State<StudentQrCardScreen> {
  final ScreenshotController _screenshotController = ScreenshotController();
  late final Future<String?> _photoUrlFuture;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _photoUrlFuture = _loadPhotoUrl();
  }

  Future<String?> _loadPhotoUrl() async {
    final studentId = widget.student.id;
    if (studentId == null || studentId.isEmpty) return null;
    final document = await FirestorePaths.students.doc(studentId).get();
    final photoUrl = document.data()?['photoUrl'];
    return photoUrl is String && photoUrl.isNotEmpty ? photoUrl : null;
  }

  Future<Uint8List?> _captureCard() async {
    await _photoUrlFuture;
    await WidgetsBinding.instance.endOfFrame;
    return _screenshotController.capture(pixelRatio: 3);
  }

  Future<void> _shareCard() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final imageBytes = await _captureCard();
      if (imageBytes == null) {
        throw StateError('تعذر تحويل كارت الطالب إلى صورة');
      }
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/student_qr_card.png');
      await file.writeAsBytes(imageBytes);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'كارت QR للطالب ${widget.student.name ?? ''}',
        ),
      );
    } catch (error) {
      _showError('تعذرت مشاركة الكارت: $error');
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _printCard() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final imageBytes = await _captureCard();
      if (imageBytes == null) {
        throw StateError('تعذر تحويل كارت الطالب إلى صورة');
      }
      final document = pw.Document();
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (_) => pw.Center(
            child: pw.Image(pw.MemoryImage(imageBytes), fit: pw.BoxFit.contain),
          ),
        ),
      );
      await Printing.layoutPdf(onLayout: (_) async => document.save());
    } catch (error) {
      _showError('تعذرت طباعة الكارت: $error');
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'cairo')),
      ),
    );
  }

  ImageProvider<Object>? _photoProvider(String? photoUrl) {
    if (photoUrl == null) return null;
    if (photoUrl.startsWith('http')) return NetworkImage(photoUrl);
    if (!photoUrl.startsWith('data:image')) return null;
    try {
      return MemoryImage(base64Decode(photoUrl.split(',').last));
    } on FormatException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final studentId = widget.student.id ?? '';
    final payload = 'SAPEEL-STUDENT:$studentId';

    return Scaffold(
      backgroundColor: _kPageBg,
      appBar: AppBar(
        backgroundColor: _kPageBg,
        foregroundColor: _kNavy,
        elevation: 0,
        title: const Text(
          'كارت QR للطالب',
          style: TextStyle(fontFamily: 'cairo', fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Screenshot(
                    controller: _screenshotController,
                    child: Container(
                      width: 340,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: _kCardBorder),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x120F172A),
                            blurRadius: 24,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      child: FutureBuilder<String?>(
                        future: _photoUrlFuture,
                        builder: (context, snapshot) {
                          final photoProvider = _photoProvider(snapshot.data);
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 88,
                                height: 88,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _kPrimaryLight,
                                  image: photoProvider == null
                                      ? null
                                      : DecorationImage(
                                          image: photoProvider,
                                          fit: BoxFit.cover,
                                        ),
                                ),
                                child: photoProvider == null
                                    ? const Icon(
                                        Icons.person_rounded,
                                        color: _kPrimary,
                                        size: 46,
                                      )
                                    : null,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                widget.student.name ?? 'الطالب',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: 'cairo',
                                  color: _kNavy,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                ),
                              ),
                              const SizedBox(height: 18),
                              QrImageView(
                                data: payload,
                                version: QrVersions.auto,
                                size: 220,
                                backgroundColor: Colors.white,
                                errorCorrectionLevel: QrErrorCorrectLevel.M,
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'امسح الكود لتسجيل الحضور',
                                style: TextStyle(
                                  fontFamily: 'cairo',
                                  color: _kHint,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isExporting ? null : _shareCard,
                      icon: const Icon(Icons.share_rounded),
                      label: const Text('مشاركة الكارت'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _kPrimary,
                        side: const BorderSide(color: _kPrimary),
                        textStyle: const TextStyle(fontFamily: 'cairo'),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _isExporting ? null : _printCard,
                      icon: const Icon(Icons.print_rounded),
                      label: const Text('طباعة'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _kPrimary,
                        textStyle: const TextStyle(fontFamily: 'cairo'),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
