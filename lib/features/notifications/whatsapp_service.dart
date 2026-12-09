import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:seba/model/activity_model_type.dart';
import 'package:seba/model/student_model.dart';
import 'package:intl/intl.dart';

/// خدمة إرسال الرسائل عبر واتساب
class WhatsAppService {
  WhatsAppService._();

  static final WhatsAppService instance = WhatsAppService._();

  /// إرسال رسالة واتساب لولي الأمر
  Future<bool> sendMessageToParent({
    required StudentModel student,
    required ActivityModel activity,
    required String teacherName,
  }) async {
    // ✅ التحقق من الشروط
    if (!_shouldSendMessage(activity)) {
      debugPrint('📵 لا يتم إرسال الرسالة: لا يوجد تقييم والطالب حاضر');
      return false;
    }

    // ✅ التحقق من رقم الهاتف
    final phone = student.phone?.trim();
    if (phone == null || phone.isEmpty) {
      debugPrint('📵 لا يوجد رقم هاتف لولي الأمر');
      return false;
    }

    // ✅ بناء نص الرسالة
    final message = _buildMessage(
      student: student,
      activity: activity,
      teacherName: teacherName,
    );

    // ✅ تحويل الرقم لصيغة دولية
    final formattedPhone = _formatPhoneNumber(phone);

    // ✅ بناء رابط واتساب
    final url = Uri.parse(
      'https://wa.me/$formattedPhone?text=${Uri.encodeComponent(message)}',
    );

    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
        debugPrint('✅ تم فتح واتساب بنجاح');
        return true;
      } else {
        debugPrint('❌ لا يمكن فتح واتساب');
        return false;
      }
    } catch (e) {
      debugPrint('❌ خطأ في فتح واتساب: $e');
      return false;
    }
  }

  /// التحقق من شروط إرسال الرسالة
  bool _shouldSendMessage(ActivityModel activity) {
    if (activity.type == ActivityType.attendance.name) {
      if (activity.attendancePresent == false) {
        return true;
      }
      if (activity.studentRating != null && activity.studentRating! > 0) {
        return true;
      }
      return false;
    }

    if (activity.type == ActivityType.exam.name) {
      if (activity.studentRating != null && activity.studentRating! > 0) {
        return true;
      }
      return false;
    }

    return false;
  }

  /// بناء نص الرسالة
  String _buildMessage({
    required StudentModel student,
    required ActivityModel activity,
    required String teacherName,
  }) {
    final studentName = student.name ?? 'الطالب';
    final parentName = student.parentName ?? 'ولي الأمر';
    final relation = student.parentRelation ?? '';

    final buffer = StringBuffer();

    // ✅ التحية
    buffer.writeln('السلام عليكم ورحمة الله وبركاته');
    buffer.writeln('الأستاذ/ة $parentName $relation المحترم/ة');
    buffer.writeln();

    // ✅ نوع النشاط
    if (activity.type == ActivityType.attendance.name) {
      if (activity.attendancePresent == false) {
        // حالة الغياب
        buffer.writeln('نحيط سيادتكم علماً بأن الطالب/ة:');
        buffer.writeln('👤 $studentName');
        buffer.writeln('❌ كان غائباً اليوم عن الحصة');
        buffer.writeln('📅 التاريخ: ${_formatDate(activity.date)}');
        if (activity.note != null && activity.note!.isNotEmpty) {
          buffer.writeln('📝 ملاحظات: ${activity.note}');
        }
        buffer.writeln();
        buffer.writeln('نرجو متابعة الأمر مع الطالب/ة.');
      } else {
        // حالة الحضور مع تقييم
        buffer.writeln('نحيط سيادتكم علماً بأن الطالب/ة:');
        buffer.writeln('👤 $studentName');
        buffer.writeln('✅ حضر اليوم الحصة');
        buffer.writeln('📅 التاريخ: ${_formatDate(activity.date)}');
        buffer.writeln();
        buffer.writeln('📊 تقييم الأداء: ${activity.studentRating}/10');
        if (activity.note != null && activity.note!.isNotEmpty) {
          buffer.writeln('📝 ملاحظات المدرس: ${activity.note}');
        }
      }
    } else if (activity.type == ActivityType.exam.name) {
      // حالة الامتحان
      buffer.writeln('نحيط سيادتكم علماً بنتيجة اختبار الطالب/ة:');
      buffer.writeln('👤 $studentName');
      buffer.writeln('📝 الاختبار: ${activity.examName ?? "غير محدد"}');
      buffer.writeln('📅 التاريخ: ${_formatDate(activity.date)}');

      if (activity.examStatus == 'حاضر') {
        buffer.writeln('✅ الحالة: حاضر');
        if (activity.currentDegree != null && activity.maxDegree != null) {
          buffer.writeln(
            '🎯 الدرجة: ${activity.currentDegree}/${activity.maxDegree}',
          );
        }
      } else {
        buffer.writeln('❌ الحالة: غائب عن الاختبار');
      }

      if (activity.studentRating != null && activity.studentRating! > 0) {
        buffer.writeln('📊 تقييم الأداء: ${activity.studentRating}/10');
      }

      if (activity.note != null && activity.note!.isNotEmpty) {
        buffer.writeln('📝 ملاحظات المدرس: ${activity.note}');
      }
    }

    // ✅ سطر واحد فقط في النهاية
    buffer.writeln();
    buffer.writeln(
      'هذه الرسالة تم إرسالها تلقائيا عبر تطبيق سبيل لمتابعة الطلاب',
    );

    return buffer.toString();
  }

  /// تنسيق التاريخ
  String _formatDate(String? dateStr) {
    if (dateStr == null) return 'غير محدد';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd/MM/yyyy', 'ar').format(date);
    } catch (_) {
      return dateStr;
    }
  }

  /// تنسيق رقم الهاتف للصيغة الدولية
  String _formatPhoneNumber(String phone) {
    var cleaned = phone.replaceAll(RegExp(r'[^\d]'), '');
    if (cleaned.isEmpty) return cleaned;

    // 00 هي بادئة الاتصال الدولي، و0020 معناها +20. الكود القديم كان
    // بيلزق 20 قدام أي رقم مش بادئ بـ20، فـ 0020 كان بيطلع 20020 والرقم
    // السعودي كان بيطلع غلط.
    while (cleaned.startsWith('00')) {
      cleaned = cleaned.substring(2);
    }

    // رقم مصري محلي: 0 + باقي الرقم (01012345678) → 201012345678
    if (cleaned.startsWith('0') && !cleaned.startsWith('20')) {
      return '20${cleaned.substring(1)}';
    }

    return cleaned;
  }
}
