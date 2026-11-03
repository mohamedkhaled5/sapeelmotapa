class RegisteredUser {
  const RegisteredUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.createdAt,
    this.inviteCode,
    this.teacherId,
    this.status,
    this.permissions = const {},
  });

  final String uid;
  final String name;
  final String email;
  final String role;
  final DateTime? createdAt;
  final String? inviteCode;
  final String? teacherId;
  final String? status;
  final Map<String, bool> permissions;
}
