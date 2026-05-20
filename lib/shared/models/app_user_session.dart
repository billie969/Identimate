class AppUserSession {
  const AppUserSession({
    required this.npm,
    required this.name,
    required this.role,
    required this.lastLoginAt,
  });

  final String npm;
  final String name;
  final String role;
  final DateTime lastLoginAt;

  factory AppUserSession.fromMap(Map<String, dynamic> map) {
    return AppUserSession(
      npm: map['user_npm']?.toString() ?? map['npm']?.toString() ?? '',
      name: map['user_name']?.toString() ?? map['name']?.toString() ?? '',
      role: map['role']?.toString() ?? 'viewer',
      lastLoginAt:
          DateTime.tryParse(map['last_login_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
