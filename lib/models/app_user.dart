class AppUser {
  AppUser({
    required this.username,
    required this.passwordHash,
    required this.role,
    this.id,
    this.patientId,
    this.createdAt,
  });

  final String? id; // Firestore doc id
  final String username;
  final String passwordHash; // store hash, not plain password
  final String role; // 'Family' or 'Staff'
  final String? patientId; // Reference to patient if role is 'Family'
  final DateTime? createdAt;

  Map<String, Object?> toMap() {
    return {
      'username': username,
      'passwordHash': passwordHash,
      'role': role,
      'patientId': patientId,
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
    };
  }

  static AppUser fromMap(String id, Map<String, Object?> data) {
    return AppUser(
      id: id,
      username: (data['username'] as String?) ?? '',
      passwordHash: (data['passwordHash'] as String?) ?? '',
      role: (data['role'] as String?) ?? 'Family',
      patientId: data['patientId'] as String?,
      createdAt: DateTime.tryParse((data['createdAt'] as String?) ?? ''),
    );
  }
}


