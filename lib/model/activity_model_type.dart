import 'package:cloud_firestore/cloud_firestore.dart';

/// كانت هذه الـ enum معرّفة بالخطأ داخل add_exam_screen.dart سابقًا.
/// نقلناها هنا لأنها جزء من تعريف النشاط نفسه، وليكون بإمكان أي شاشة
/// تستورد activity_model_type.dart استخدامها مباشرة.
enum ActivityType { attendance, exam }

class ActivityModel {
  String? id;
  String? type;
  String? date;

  /// المجموعة التي يتبع لها هذا النشاط (حضور/امتحان).
  /// ضرورية لأن الطالب ممكن يكون منضم لأكتر من مجموعة،
  /// وكل مجموعة لازم يكون ليها سجلاتها المستقلة.
  String? groupId;

  bool? attendancePresent;

  String? examName;
  String? examStatus;
  String? currentDegree;
  String? maxDegree;

  String? note;

  /// Private teacher note. For old records this falls back to [note].
  String? privateNote;

  /// Note intended for parents; only show it when [isParentNoteVisible] is true.
  String? parentNote;

  /// Whether [parentNote] is visible to the parent. Missing values mean false.
  bool? isParentNoteVisible;

  /// تقييم الطالب
  double? studentRating;

  ActivityModel({
    this.id,
    this.type,
    this.date,
    this.groupId,
    this.attendancePresent,
    this.examName,
    this.examStatus,
    this.currentDegree,
    this.maxDegree,
    this.note,
    this.privateNote,
    this.parentNote,
    this.isParentNoteVisible,
    required this.studentRating,
  });

  Map<String, dynamic> toMap() {
    final data = <String, dynamic>{
      "type": type,
      "date": date,
      "groupId": groupId,
      "attendancePresent": attendancePresent,
      "examName": examName,
      "examStatus": examStatus,
      "currentDegree": currentDegree,
      "maxDegree": maxDegree,
      "note": note,
      "studentRating": studentRating,
    };
    // الملاحظة الخاصة مش بتتخزن في مستند النشاط: ولي الأمر بيقرا
    // المستند ده. بتتخزن في privateNotes/{id} بدالها.
    if (parentNote != null) data['parentNote'] = parentNote;
    if (isParentNoteVisible != null) {
      data['isParentNoteVisible'] = isParentNoteVisible;
    }
    return data;
  }

  factory ActivityModel.fromFirestore(DocumentSnapshot doc) {
    final json = doc.data() as Map<String, dynamic>;

    return ActivityModel(
      id: doc.id,
      type: json["type"],
      date: json["date"],
      groupId: json["groupId"],
      attendancePresent: json["attendancePresent"],
      examName: json["examName"],
      examStatus: json["examStatus"],
      currentDegree: json["currentDegree"],
      maxDegree: json["maxDegree"],
      note: json["note"],
      privateNote: json['privateNote'] as String? ?? json['note'] as String?,
      parentNote: json['parentNote'] as String?,
      isParentNoteVisible: json['isParentNoteVisible'] as bool? ?? false,
      studentRating: json["studentRating"],
    );
  }
}
