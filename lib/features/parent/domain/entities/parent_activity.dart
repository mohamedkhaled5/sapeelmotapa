class ParentActivity {
  const ParentActivity({
    this.type,
    this.date,
    this.groupId,
    this.attendancePresent,
    this.examName,
    this.currentDegree,
    this.maxDegree,
    this.parentNote,
    this.isParentNoteVisible = false,
    this.studentRating,
  });

  final String? type;
  final String? date;
  final String? groupId;
  final bool? attendancePresent;
  final String? examName;
  final String? currentDegree;
  final String? maxDegree;
  final String? parentNote;
  final bool isParentNoteVisible;
  final double? studentRating;
}
