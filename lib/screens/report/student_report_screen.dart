import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:seba/screens/student/student_profile/add_exam.dart/add_exam_screen.dart';
import 'package:seba/screens/student/student_profile/attendance_operation/add_attendance_state.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:seba/features/assistant/app_session.dart';
import 'package:seba/model/student_model.dart';
import 'package:seba/screens/report/report_data_service.dart';
import 'package:seba/screens/report/student_report_data.dart';
import 'package:seba/screens/report/student_report_pdf_builder.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';

// ================== نظام الألوان الموحّد للشاشة ==================
const _kNavy = Color(0xFF16213E);
const _kNavyLight = Color(0xFF24365C);
const _kIconBg = Color(0xFFEAF1FB);
const _kPageBg = Color(0xFFF6F8FB);
const _kHint = Color(0xFF9AA3B2);
const _kCardBorder = Color(0xFFEBEEF3);
const _kSuccess = Color(0xFF2E9E6B);
const _kSuccessBg = Color(0xFFE4F5EC);
const _kDanger = Color(0xFFD1483F);
const _kDangerBg = Color(0xFFFBE9E7);

/// تقرير مباشر بملخص بيانات الطالب وحضوره وتقييماته ونتائجه في الاختبارات.
class StudentReportScreen extends StatefulWidget {
  const StudentReportScreen({super.key, required this.student});

  final StudentModel student;

  @override
  State<StudentReportScreen> createState() => _StudentReportScreenState();
}

class _StudentReportScreenState extends State<StudentReportScreen> {
  late Future<StudentReportData> _reportFuture;
  bool _isExportingPdf = false;
  bool _isSharingReport = false;

  @override
  void initState() {
    super.initState();
    _reportFuture = ReportDataService().buildReportForStudent(widget.student);
  }

  Future<void> _exportPdf(StudentReportData data) async {
    setState(() => _isExportingPdf = true);
    try {
      final pdfDoc = await StudentReportPdfBuilder.build(data);
      if (!mounted) return;
      await Printing.layoutPdf(
        onLayout: (format) => pdfDoc.save(),
        name: 'تقرير_${widget.student.name ?? 'طالب'}.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('تعذر إنشاء التقرير: $e')));
      }
    } finally {
      if (mounted) setState(() => _isExportingPdf = false);
    }
  }

  Future<void> _callParent() async {
    final phone = widget.student.phone;
    if (phone == null || phone.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("لا يوجد رقم هاتف مسجل")));
      return;
    }
    await launchUrl(Uri.parse("tel:$phone"));
  }

  /// لو الطالب في أكتر من مجموعة، بنسأله يختار أنهي مجموعة قبل ما
  /// يفتح شاشة إضافة حضور/امتحان (لأن كل نشاط لازم يتربط بمجموعة).
  Future<String?> _pickGroupId(StudentReportData data) async {
    if (data.groupSections.length == 1) {
      return data.groupSections.first.group.id;
    }

    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              const Text(
                "اختر المجموعة",
                style: TextStyle(
                  fontFamily: 'cairo',
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              ...data.groupSections.map((section) {
                return ListTile(
                  title: Text(
                    "${section.group.subject ?? ''} - ${section.group.grade ?? ''}",
                    style: const TextStyle(fontFamily: 'cairo'),
                  ),
                  onTap: () => Navigator.pop(context, section.group.id),
                );
              }),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> shareScreen(StudentReportData data) async {
    if (_isSharingReport) return;
    setState(() => _isSharingReport = true);

    try {
      final screenWidth = MediaQuery.sizeOf(context).width;
      final bytes = await ScreenshotController().captureFromLongWidget(
        _buildShareableReport(data, width: screenWidth),
        context: context,
        constraints: BoxConstraints(
          minWidth: screenWidth,
          maxWidth: screenWidth,
          maxHeight: double.infinity,
        ),
        pixelRatio: 2,
        delay: const Duration(milliseconds: 300),
      );

      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/student_report_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text:
              """
السلام عليكم ورحمة الله وبركاته

تقرير الطالب/ة: ${widget.student.name ?? 'طالب'}

""",
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('تعذرت مشاركة التقرير: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSharingReport = false);
    }
  }

  Widget _buildShareableReport(
    StudentReportData data, {
    required double width,
  }) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        width: width,
        color: _kPageBg,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'ملخص الطالب',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'cairo',
                fontWeight: FontWeight.bold,
                fontSize: 20,
                color: _kNavy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'تاريخ التقرير: ${data.generatedAt.toLocal().toString().substring(0, 16)}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'cairo',
                fontSize: 11,
                color: _kHint,
              ),
            ),
            const SizedBox(height: 14),
            _buildHeaderCard(data),
            const SizedBox(height: 14),
            _buildAttendanceCard(data),
            const SizedBox(height: 14),
            _buildPerformanceCard(data),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kPageBg,
      appBar: AppBar(
        backgroundColor: _kNavy,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "بيانات الطالب",
          style: TextStyle(
            fontFamily: 'cairo',
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
      body: FutureBuilder<StudentReportData>(
        future: _reportFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('حدث خطأ: ${snapshot.error}'));
          }

          final data = snapshot.data!;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    _buildHeaderCard(data),
                    const SizedBox(height: 14),
                    _buildAttendanceCard(data),
                    const SizedBox(height: 14),
                    _buildPerformanceCard(data),
                  ],
                ),
              ),
              _buildActionBar(data),
            ],
          );
        },
      ),
    );
  }

  // ================== بطاقة بيانات الطالب ==================
  Widget _buildHeaderCard(StudentReportData data) {
    final student = data.student;

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: _kIconBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: _kNavy,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      student.name ?? '',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontFamily: 'cairo',
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      alignment: WrapAlignment.end,
                      children: data.groupSections
                          .map(
                            (s) => _miniTag(
                              Icons.menu_book_rounded,
                              "${s.group.subject ?? ''} - ${s.group.grade ?? ''}",
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniTag(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _kIconBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            style: const TextStyle(
              fontFamily: 'cairo',
              fontSize: 10.5,
              color: _kNavy,
            ),
          ),
          const SizedBox(width: 4),
          Icon(icon, size: 12, color: _kNavy),
        ],
      ),
    );
  }

  // ================== بطاقة الحضور والغياب (مجمّعة لكل المجموعات) ==================
  // إدراج عرض التقييم داخل بطاقة الحضور والغياب
  Widget _buildAttendanceCard(StudentReportData data) {
    final avgRating = data.overallAverageAttendancePercentagerate;

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cardTitle("الحضور والتقييم", Icons.event_available_rounded),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _statTile(
                  value: "${data.totalPresent}",
                  label: "يوم حضور",
                  icon: Icons.check_circle_rounded,
                  color: _kSuccess,
                  background: _kSuccessBg,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _statTile(
                  value: "${data.totalAbsent}",
                  label: "يوم غياب",
                  icon: Icons.cancel_rounded,
                  color: _kDanger,
                  background: _kDangerBg,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            decoration: BoxDecoration(
              color: _kIconBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "${avgRating.toStringAsFixed(0)}%",
                  style: const TextStyle(
                    fontFamily: 'cairo',
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: _kNavy,
                  ),
                ),
                const Text(
                  "متوسط تقييم الأداء والحضور",
                  style: TextStyle(
                    fontFamily: 'cairo',
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statTile({
    required String value,
    required String label,
    required IconData icon,
    required Color color,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'cairo',
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'cairo',
              fontSize: 11.5,
              color: _kNavyLight,
            ),
          ),
        ],
      ),
    );
  }

  // ================== بطاقة الأداء في الامتحانات ==================
  Widget _buildPerformanceCard(StudentReportData data) {
    final average = data.overallAverageExamPercentage;

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cardTitle("الأداء في الاختبارات", Icons.insights_rounded),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                width: 74,
                height: 74,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: (average / 100).clamp(0, 1),
                      strokeWidth: 7,
                      backgroundColor: _kCardBorder,
                      valueColor: const AlwaysStoppedAnimation(_kNavy),
                    ),
                    Text(
                      "${average.toStringAsFixed(0)}%",
                      style: const TextStyle(
                        fontFamily: 'cairo',
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: _kNavy,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      "${data.totalExamsCount} اختبار مُسجَّل",
                      style: const TextStyle(
                        fontFamily: 'cairo',
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      "متوسط الدرجات لكل المواد",
                      style: TextStyle(
                        fontFamily: 'cairo',
                        fontSize: 12,
                        color: _kHint,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ================== شريط الإجراءات السفلي ==================
  Widget _buildActionBar(StudentReportData data) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Spacer(),

          if (AppSession.hasPermission('attendance'))
            _actionButton(
              icon: Icons.event_available_rounded,
              label: "تسجيل حضور",
              onTap: () async {
                final gid = await _pickGroupId(data);
                if (gid == null || !mounted) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddAttendanceState(
                      student: widget.student,
                      groupId: gid,
                    ),
                  ),
                );
              },
            ),
          const Spacer(),
          if (AppSession.hasPermission('exams'))
            _actionButton(
              icon: Icons.assignment_rounded,
              label: "إضافة اختبار",
              onTap: () async {
                final gid = await _pickGroupId(data);
                if (gid == null || !mounted) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        AddExamScreen(student: widget.student, groupId: gid),
                  ),
                );
              },
            ),
          const Spacer(),

          _actionButton(
            icon: Icons.phone_rounded,
            label: "تواصل مع ولي الأمر",
            onTap: _callParent,
          ),
          const Spacer(),

          if (AppSession.hasPermission('reports'))
            _actionButton(
              icon: Icons.picture_as_pdf_rounded,
              label: "تقرير PDF",
              isPrimary: true,
              isLoading: _isExportingPdf,
              onTap: _isExportingPdf ? null : () => _exportPdf(data),
            ),
          const Spacer(),
          _actionButton(
            icon: Icons.share,
            label: "مشاركة",
            isLoading: _isSharingReport,
            onTap: _isSharingReport ? null : () => shareScreen(data),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    bool isPrimary = false,
    bool isLoading = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isPrimary ? _kNavy : _kIconBg,
                shape: BoxShape.circle,
              ),
              child: isLoading
                  ? Padding(
                      padding: const EdgeInsets.all(13),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: isPrimary ? Colors.white : _kNavy,
                      ),
                    )
                  : Icon(
                      icon,
                      color: isPrimary ? Colors.white : _kNavy,
                      size: 21,
                    ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: 66,
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(
                  fontFamily: 'cairo',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================== عناصر مشتركة ==================
  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kCardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A16213E),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _cardTitle(String title, IconData icon) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: const BoxDecoration(
            color: _kIconBg,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: _kNavy, size: 17),
        ),
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'cairo',
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
      ],
    );
  }
}
