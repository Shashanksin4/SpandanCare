class AppUser {
  AppUser({
    required this.username,
    required this.passwordHash,
    required this.role,
    this.id,
    this.patientId,
    this.createdAt,
    this.isActive = true,
  });

  final String? id; // Firestore doc id
  final String username;
  final String passwordHash; // store hash, not plain password
  final String role; // 'Admin' or 'Staff'
  final String? patientId; // Deprecated, kept for compatibility
  final DateTime? createdAt;
  final bool isActive; // Staff status: active/inactive

  Map<String, Object?> toMap() {
    return {
      'username': username,
      'passwordHash': passwordHash,
      'role': role,
      'patientId': patientId,
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
      'isActive': isActive,
    };
  }

  static AppUser fromMap(String id, Map<String, Object?> data) {
    return AppUser(
      id: id,
      username: (data['username'] as String?) ?? '',
      passwordHash: (data['passwordHash'] as String?) ?? '',
      role: (data['role'] as String?) ?? 'Staff',
      patientId: data['patientId'] as String?,
      createdAt: DateTime.tryParse((data['createdAt'] as String?) ?? ''),
      isActive: (data['isActive'] as bool?) ?? true,
    );
  }
}


