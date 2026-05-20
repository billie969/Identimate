class NameModel {
  final String name;
  final String npm;

  NameModel({required this.name, required this.npm});

  Map<String, String> toMap() {
    return {'name': name, 'npm': npm};
  }

  factory NameModel.fromMap(Map<String, dynamic> map) {
    return NameModel(
      name: (map['name'] ?? '').toString(),
      npm: (map['npm'] ?? '').toString(),
    );
  }
}
