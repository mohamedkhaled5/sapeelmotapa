import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:seba/model/activity_model_type.dart';
import 'package:seba/model/student_model.dart';
import 'package:seba/features/auth/firestore_path.dart';
import 'package:seba/features/notifications/whatsapp_service.dart';

// ================== نظام الألوان الحديث والموحد ==================
const _kPrimary = Color(0xFF4F46E5);
const _kPrimaryLight = Color(0xFFEEF2FF);
const _kNavy = Color(0xFF0F172A);
const _kNavyLight = Color(0xFF334155);
const _kPageBg = Color(0xFFF8FAFC);
const _kHint = Color(0xFF64748B);
const _kCardBorder = Color(0xFFE2E8F0);
const _kSuccess = Color(0xFF10B981);
const _kSuccessBg = Color(0xFFECFDF5);
const _kDanger = Color(0xFFEF4444);
const _kDangerBg = Color(0xFFFEF2F2);

class EditAttendanceState extends StatefulWidget {
  final StudentModel student;
  final ActivityModel activity;

  const EditAttendanceState({
    super.key,
    required this.student,
    required this.activity,
  });

  @override
  State<EditAttendanceState> createState() => _EditAttendanceStateState();
}

class _EditAttendanceStateState extends State<EditAttendanceState> {
  bool? isPresent;
  late DateTime date;
  bool editDate = false;
  bool isLoading = false;
  late TextEditingController privateNoteController;
  late TextEditingController parentNoteController;
  bool _showParentNote = false;
  double studentRating = 0.0;

  // ✅ حفظ القيم الأصلية للمقارنة
  late double _originalRating;
  late bool _originalPresent;

  @override
  void initState() {
    super.initState();
    privateNoteController = TextEditingController(
      text: widget.activity.privateNote ?? widget.activity.note ?? '',
    );
    parentNoteController = TextEditingController(
      text: widget.activity.parentNote ?? '',
    );
    _showParentNote = widget.activity.isParentNoteVisible ?? false;
    date = DateTime.parse(widget.activity.date ?? DateTime.now().toString());
    isPresent = widget.activity.attendancePresent ?? true;
    studentRating = (widget.activity.studentRating ?? 0.0).toDouble();

    // ✅ حفظ القيم الأصلية
    _originalRating = studentRating;
    _originalPresent = isPresent ?? true;
  }

  @override
  void dispose() {
    privateNoteController.dispose();
    parentNoteController.dispose();
    super.dispose();
  }

  Future<void> updateAttendance() async {
    final activityId = widget.activity.id;
    final studentId = widget.student.id;

    if (activityId == null ||
        activityId.isEmpty ||
        studentId == null ||
        studentId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('خطأ: تعذر العثور على معرّف النشاط أو الطالب'),
        ),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final privateNote = privateNoteController.text.trim().isEmpty
          ? null
          : privateNoteController.text.trim();
      final enteredParentNote = _showParentNote
          ? parentNoteController.text.trim()
          : null;
      final parentNote = enteredParentNote?.isEmpty == true
          ? null
          : enteredParentNote;
      // ✅ 1. تحديث النشاط في Firestore
      await FirestorePaths.studentActivities(studentId).doc(activityId).update({
        "date": date.toIso8601String(),
        "attendancePresent": isPresent ?? true,
        "note": null,
        "privateNote": privateNote,
        "parentNote": parentNote,
        "isParentNoteVisible": _showParentNote && parentNote != null,
        "studentRating": studentRating,
      });

      if (!mounted) return;

      // ✅ 2. إنشاء نموذج النشاط المحدث
      final updatedActivity = ActivityModel(
        id: activityId,
        type: "attendance",
        date: date.toIso8601String(),
        groupId: widget.activity.groupId,
        attendancePresent: isPresent,
        note: null,
        privateNote: privateNote,
        parentNote: parentNote,
        isParentNoteVisible: _showParentNote && parentNote != null,
        studentRating: studentRating,
      );

      // ✅ 3. التحقق من شروط إرسال الرسالة
      final shouldSendMessage = _shouldSendWhatsAppMessageOnEdit();

      if (shouldSendMessage) {
        setState(() => isLoading = false);
        await _showSendMessageDialog(updatedActivity);
      } else {
        setState(() => isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تحديث البيانات بنجاح'),
            backgroundColor: _kSuccess,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('حدث خطأ أثناء التحديث: $e'),
          backgroundColor: _kDanger,
        ),
      );
    }
  }

  /// ✅ التحقق من شروط إرسال الرسالة عند التعديل
  bool _shouldSendWhatsAppMessageOnEdit() {
    // ✅ 1. تم إضافة تقييم جديد (كان 0 وبقى > 0)
    if (studentRating > 0 && _originalRating == 0) {
      return true;
    }

    // ✅ 2. تم تغيير التقييم (من قيمة > 0 لقيمة مختلفة)
    if (studentRating > 0 && studentRating != _originalRating) {
      return true;
    }

    // ✅ 3. تغيرت الحالة من حاضر إلى غائب
    if (isPresent == false && _originalPresent == true) {
      return true;
    }

    return false;
  }

  /// ✅ عرض نافذة الإرسال
  Future<void> _showSendMessageDialog(ActivityModel activity) async {
    final sendMessage = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.message_rounded, color: Color(0xFF25D366)),
            SizedBox(width: 10),
            Text(
              'إرسال رسالة لولي الأمر؟',
              style: TextStyle(
                fontFamily: 'cairo',
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
        content: Text(
          _getMessagePreview(),
          style: const TextStyle(fontFamily: 'cairo', fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'لاحقاً',
              style: TextStyle(fontFamily: 'cairo', color: Colors.grey),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.send_rounded, size: 18),
            label: const Text('إرسال', style: TextStyle(fontFamily: 'cairo')),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );

    if (sendMessage == true) {
      final teacherName = await _getTeacherName();
      final success = await WhatsAppService.instance.sendMessageToParent(
        student: widget.student,
        activity: activity,
        teacherName: teacherName,
      );

      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ تم فتح واتساب بنجاح'),
            backgroundColor: _kSuccess,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ تعذر فتح واتساب'),
            backgroundColor: _kDanger,
          ),
        );
      }
    }

    if (mounted) Navigator.pop(context, true);
  }

  String _getMessagePreview() {
    if (isPresent == false && _originalPresent == true) {
      return 'سيتم إرسال رسالة لولي الأمر تفيد بغياب الطالب.';
    }
    return 'سيتم إرسال رسالة لولي الأمر تحتوي على تقييم الطالب (${studentRating.toStringAsFixed(1)}/10).';
  }

  /// ✅ جلب اسم المدرس
  Future<String> _getTeacherName() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return 'المدرس';

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      return doc.data()?['name'] ?? 'المدرس';
    } catch (e) {
      return 'المدرس';
    }
  }

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );

    if (picked != null) setState(() => date = picked);
  }

  Widget _cardShell({required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kCardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _statusChip({required bool present}) {
    final selected = isPresent == present;
    final color = present ? _kSuccess : _kDanger;
    final bgColor = present ? _kSuccessBg : _kDangerBg;

    return ChoiceChip(
      label: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              present ? Icons.check_circle_rounded : Icons.cancel_rounded,
              size: 20,
              color: selected ? color : _kHint,
            ),
            const SizedBox(width: 8),
            Text(
              present ? "حاضر" : "غائب",
              style: TextStyle(
                fontFamily: "cairo",
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: selected ? color : _kNavyLight,
              ),
            ),
          ],
        ),
      ),
      selected: selected,
      onSelected: (_) => setState(() => isPresent = present),
      showCheckmark: false,
      elevation: 0,
      pressElevation: 0,
      shadowColor: Colors.transparent,
      backgroundColor: Colors.white,
      selectedColor: bgColor,
      side: BorderSide(
        color: selected ? color : _kCardBorder,
        width: selected ? 1.8 : 1.0,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kPageBg,
      appBar: AppBar(
        backgroundColor: _kPageBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: _kNavy,
        centerTitle: false,
        title: const Text(
          "تعديل الحضور",
          style: TextStyle(
            fontFamily: 'cairo',
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: _kNavy,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ================== الملاحظات ==================
            _cardShell(
              child: TextField(
                controller: privateNoteController,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontFamily: 'cairo',
                  fontSize: 14,
                  color: _kNavy,
                ),
                decoration: InputDecoration(
                  hintText: "ملاحظات خاصة (لن تظهر لولي الأمر)",
                  hintStyle: const TextStyle(
                    fontFamily: 'cairo',
                    fontSize: 13.5,
                    color: _kHint,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  prefixIcon: const Icon(
                    Icons.edit_note_rounded,
                    color: _kPrimary,
                    size: 24,
                  ),
                ),
                maxLines: 2,
              ),
            ),
            _cardShell(
              child: Row(
                children: [
                  Switch.adaptive(
                    value: _showParentNote,
                    activeColor: _kPrimary,
                    onChanged: (value) =>
                        setState(() => _showParentNote = value),
                  ),
                  const Expanded(
                    child: Text(
                      'إظهار ملاحظات لولي الأمر',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontFamily: 'cairo', color: _kNavy),
                    ),
                  ),
                ],
              ),
            ),
            if (_showParentNote)
              _cardShell(
                child: TextField(
                  controller: parentNoteController,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontFamily: 'cairo',
                    fontSize: 14,
                    color: _kNavy,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'ملاحظات لولي الأمر',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    prefixIcon: Icon(
                      Icons.edit_note_rounded,
                      color: _kPrimary,
                      size: 24,
                    ),
                  ),
                  maxLines: 2,
                ),
              ),

            // ================== تقييم الطالب ==================
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "تقييم الطالب",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    fontFamily: "cairo",
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: Colors.amber,
                      size: 30,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "${studentRating.toStringAsFixed(1)} / 10",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        fontFamily: "cairo",
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: studentRating,
                  min: 0,
                  max: 10,
                  divisions: 20,
                  label: studentRating.toStringAsFixed(1),
                  activeColor: Colors.amber,
                  inactiveColor: Colors.grey.shade300,
                  onChanged: (value) {
                    setState(() {
                      studentRating = value;
                    });
                  },
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    Text(
                      "ضعيف",
                      style: TextStyle(color: Colors.red, fontFamily: "cairo"),
                    ),
                    Text(
                      "متوسط",
                      style: TextStyle(
                        color: Colors.orange,
                        fontFamily: "cairo",
                      ),
                    ),
                    Text(
                      "ممتاز",
                      style: TextStyle(
                        color: Colors.green,
                        fontFamily: "cairo",
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // ================== التاريخ ==================
            _cardShell(
              child: Row(
                children: [
                  Switch.adaptive(
                    value: editDate,
                    activeColor: _kPrimary,
                    onChanged: (value) => setState(() => editDate = value),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          "تعديل التاريخ",
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontFamily: 'cairo',
                            fontWeight: FontWeight.bold,
                            fontSize: 14.5,
                            color: _kNavy,
                          ),
                        ),
                        const SizedBox(height: 2),
                        GestureDetector(
                          onTap: editDate ? pickDate : null,
                          child: Text(
                            "${date.day}/${date.month}/${date.year}",
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontFamily: 'cairo',
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: editDate ? _kPrimary : _kHint,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: _kPrimaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.calendar_today_rounded,
                      color: _kPrimary,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                "حالة الطالب",
                style: TextStyle(
                  fontFamily: 'cairo',
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: _kNavy,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _statusChip(present: true)),
                const SizedBox(width: 12),
                Expanded(child: _statusChip(present: false)),
              ],
            ),

            const SizedBox(height: 36),

            // ================== زر التحديث ==================
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: isLoading ? null : updateAttendance,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kPrimary,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shadowColor: _kPrimary.withValues(alpha: 0.3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "تحديث الحضور",
                            style: TextStyle(
                              fontFamily: 'cairo',
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          SizedBox(width: 10),
                          Icon(Icons.save_rounded, size: 22),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
