class AppUser {
  const AppUser({
    required this.npm,
    required this.name,
    required this.password,
    required this.createdAt,
    required this.updatedAt,
  });

  final String npm;
  final String name;
  final String password;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      npm: map['npm']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      password: map['password']?.toString() ?? '',
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(map['updated_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
