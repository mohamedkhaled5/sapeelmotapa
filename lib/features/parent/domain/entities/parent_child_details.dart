class ParentChildDetails {
  const ParentChildDetails({
    required this.studentName,
    required this.teacherName,
    required this.groupIds,
    required this.groups,
  });

  final String? studentName;
  final String teacherName;
  final List<String> groupIds;
  final List<ParentGroup> groups;
}

class ParentGroup {
  const ParentGroup({required this.id, this.name, this.subject, this.grade});

  final String id;
  final String? name;
  final String? subject;
  final String? grade;
}
