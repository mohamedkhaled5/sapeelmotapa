import 'package:seba/features/auth/firestore_path.dart';

enum QrAttendanceStatus {
  success,
  alreadyRecorded,
  notInGroup,
  notFound,
  invalidQr,
}

class QrAttendanceResult {
  const QrAttendanceResult({required this.status, this.studentName});

  final QrAttendanceStatus status;
  final String? studentName;
}

class QrAttendanceService {
  static const _payloadPrefix = 'SAPEEL-STUDENT:';

  Future<QrAttendanceResult> recordAttendanceByQr({
    required String rawQrPayload,
    required String groupId,
  }) async {
    if (!rawQrPayload.startsWith(_payloadPrefix)) {
      return const QrAttendanceResult(status: QrAttendanceStatus.invalidQr);
    }

    final studentId = rawQrPayload.substring(_payloadPrefix.length).trim();
    if (studentId.isEmpty) {
      return const QrAttendanceResult(status: QrAttendanceStatus.invalidQr);
    }

    final studentDocument = await FirestorePaths.students.doc(studentId).get();
    if (!studentDocument.exists) {
      return const QrAttendanceResult(status: QrAttendanceStatus.notFound);
    }

    final studentData = studentDocument.data();
    final studentName = studentData?['name'] as String?;
    final groupIds = (studentData?['groupIds'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .toSet();

    // الكارت فيه معرّف الطالب بس، فأي طالب يقدر يتحضّر في أي مجموعة.
    // لازم نتأكد إنه فعلاً عضو في المجموعة اللي بنسجل فيها.
    if (!groupIds.contains(groupId)) {
      return QrAttendanceResult(
        status: QrAttendanceStatus.notInGroup,
        studentName: studentName,
      );
    }

    final now = DateTime.now();
    final attendanceRecords = await FirestorePaths.studentActivities(
      studentId,
    ).where('type', isEqualTo: 'attendance').get();

    final alreadyRecorded = attendanceRecords.docs.any((document) {
      final data = document.data();
      if (data['groupId'] != groupId) return false;

      final dateValue = data['date'];
      if (dateValue is! String) return false;
      final date = DateTime.tryParse(dateValue)?.toLocal();
      return date != null &&
          date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
    });

    if (alreadyRecorded) {
      return QrAttendanceResult(
        status: QrAttendanceStatus.alreadyRecorded,
        studentName: studentName,
      );
    }

    await FirestorePaths.studentActivities(studentId).add({
      'type': 'attendance',
      'date': now.toIso8601String(),
      'groupId': groupId,
      'attendancePresent': true,
      'note': null,
      'studentRating': 0.0,
    });

    return QrAttendanceResult(
      status: QrAttendanceStatus.success,
      studentName: studentName,
    );
  }
}
