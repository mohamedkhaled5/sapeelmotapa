class ChildLink {
  const ChildLink({
    required this.studentCode,
    required this.teacherId,
    required this.studentId,
  });

  final String studentCode;
  final String teacherId;
  final String studentId;
}

class InvalidStudentCodeException implements Exception {
  const InvalidStudentCodeException();
}
