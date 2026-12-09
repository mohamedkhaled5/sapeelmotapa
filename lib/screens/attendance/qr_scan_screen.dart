import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:seba/features/attendance/qr_attendance_service.dart';
import 'package:seba/features/auth/firestore_path.dart';
import 'package:seba/model/student_model.dart';
import 'package:seba/screens/student/student_profile/attendance_operation/add_attendance_state.dart';

const _kPrimary = Color(0xFF4F46E5);
const _kPrimaryLight = Color(0xFFEEF2FF);
const _kNavy = Color(0xFF0F172A);
const _kHint = Color(0xFF64748B);
const _kSuccess = Color(0xFF10B981);
const _kDanger = Color(0xFFEF4444);

class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key, required this.groupId, this.groupName});

  final String groupId;
  final String? groupName;

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  final MobileScannerController _scannerController = MobileScannerController();
  final QrAttendanceService _attendanceService = QrAttendanceService();

  bool _isProcessing = false;
  QrAttendanceResult? _lastResult;
  String? _processingError;

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;
    String? payload;
    for (final barcode in capture.barcodes) {
      if (barcode.rawValue != null) {
        payload = barcode.rawValue;
        break;
      }
    }
    if (payload == null) return;

    setState(() {
      _isProcessing = true;
      _lastResult = null;
      _processingError = null;
    });

    try {
      await _scannerController.stop();
      final result = await _attendanceService.recordAttendanceByQr(
        rawQrPayload: payload,
        groupId: widget.groupId,
      );
      await HapticFeedback.mediumImpact();
      if (mounted) setState(() => _lastResult = result);
    } catch (error) {
      if (mounted) {
        setState(() => _processingError = 'تعذر تسجيل الحضور: $error');
      }
    } finally {
      await Future<void>.delayed(const Duration(seconds: 2));
      if (mounted) {
        try {
          await _scannerController.start();
        } catch (error) {
          if (mounted) {
            setState(
              () => _processingError = 'تعذر تشغيل الكاميرا مجددًا: $error',
            );
          }
        }
        if (mounted) setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _manualAttendance() async {
    try {
      await _scannerController.stop();
      final students = await FirestorePaths.students
          .where('groupIds', arrayContains: widget.groupId)
          .get();
      final candidates = students.docs.map(StudentModel.fromFirestore).toList();

      if (!mounted) return;
      if (candidates.isEmpty) {
        _showMessage('لا يوجد طلاب في هذه المجموعة');
        return;
      }

      final student = await showModalBottomSheet<StudentModel>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Text(
                  'اختر الطالب لتسجيل حضوره يدويًا',
                  style: TextStyle(
                    fontFamily: 'cairo',
                    color: _kNavy,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              ...candidates.map(
                (candidate) => ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: _kPrimaryLight,
                    child: Icon(Icons.person_rounded, color: _kPrimary),
                  ),
                  title: Text(
                    candidate.name ?? 'طالب',
                    style: const TextStyle(fontFamily: 'cairo'),
                  ),
                  onTap: () => Navigator.pop(context, candidate),
                ),
              ),
            ],
          ),
        ),
      );

      if (!mounted) return;
      if (student != null) {
        await Navigator.push<void>(
          context,
          MaterialPageRoute(
            builder: (_) =>
                AddAttendanceState(student: student, groupId: widget.groupId),
          ),
        );
      }
    } catch (error) {
      _showMessage('تعذر تحميل الطلاب: $error');
    } finally {
      if (mounted && !_isProcessing) {
        try {
          await _scannerController.start();
        } catch (error) {
          _showMessage('تعذر تشغيل الكاميرا: $error');
        }
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'cairo')),
      ),
    );
  }

  String _resultText(QrAttendanceResult result) {
    switch (result.status) {
      case QrAttendanceStatus.success:
        return 'تم تسجيل الحضور';
      case QrAttendanceStatus.alreadyRecorded:
        return 'الحضور مسجل بالفعل';
      case QrAttendanceStatus.notInGroup:
        return 'الطالب مش في المجموعة دي';
      case QrAttendanceStatus.notFound:
      case QrAttendanceStatus.invalidQr:
        return 'كارت غير معروف';
    }
  }

  Color _resultColor(QrAttendanceResult result) {
    switch (result.status) {
      case QrAttendanceStatus.success:
        return _kSuccess;
      case QrAttendanceStatus.alreadyRecorded:
        return _kPrimary;
      case QrAttendanceStatus.notInGroup:
      case QrAttendanceStatus.notFound:
      case QrAttendanceStatus.invalidQr:
        return _kDanger;
    }
  }

  @override
  void dispose() {
    unawaited(_scannerController.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _kNavy,
        title: Text(
          widget.groupName == null
              ? 'مسح QR للحضور'
              : 'حضور ${widget.groupName}',
          style: const TextStyle(
            fontFamily: 'cairo',
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: _manualAttendance,
            icon: const Icon(Icons.edit_calendar_rounded),
            label: const Text('يدوي'),
            style: TextButton.styleFrom(
              foregroundColor: _kPrimary,
              textStyle: const TextStyle(fontFamily: 'cairo'),
            ),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(controller: _scannerController, onDetect: _onDetect),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 3),
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),
          if (_lastResult != null || _processingError != null)
            Positioned(
              top: 20,
              left: 16,
              right: 16,
              child: _ResultCard(
                result: _lastResult,
                error: _processingError,
                resultText: _lastResult == null
                    ? null
                    : _resultText(_lastResult!),
                resultColor: _lastResult == null
                    ? _kDanger
                    : _resultColor(_lastResult!),
              ),
            ),
          if (_isProcessing)
            const Positioned(
              bottom: 32,
              left: 0,
              right: 0,
              child: Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.result,
    required this.error,
    required this.resultText,
    required this.resultColor,
  });

  final QrAttendanceResult? result;
  final String? error;
  final String? resultText;
  final Color resultColor;

  @override
  Widget build(BuildContext context) {
    final message = error ?? resultText ?? '';
    final studentName = result?.studentName;
    return Material(
      color: Colors.white,
      elevation: 8,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(
              error == null ? Icons.check_circle_rounded : Icons.error_rounded,
              color: resultColor,
              size: 30,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    studentName == null || studentName.isEmpty
                        ? message
                        : '$studentName — $message',
                    style: TextStyle(
                      fontFamily: 'cairo',
                      color: resultColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (error == null && studentName != null)
                    const Text(
                      'تمت معالجة الكود',
                      style: TextStyle(
                        fontFamily: 'cairo',
                        color: _kHint,
                        fontSize: 12,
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
