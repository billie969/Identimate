class ActivityPost {
  const ActivityPost({
    required this.id,
    required this.userNpm,
    required this.authorName,
    required this.authorNpm,
    required this.photoPath,
    required this.caption,
    required this.createdAt,
  });

  final String id;
  final String userNpm;
  final String authorName;
  final String authorNpm;
  final String photoPath;
  final String caption;
  final DateTime createdAt;

  factory ActivityPost.fromMap(Map<String, dynamic> map) {
    return ActivityPost(
      id: map['id']?.toString() ?? '',
      userNpm: map['user_npm']?.toString() ?? '',
      authorName: map['author_name']?.toString() ?? '',
      authorNpm: map['author_npm']?.toString() ?? '',
      photoPath: map['photo_path']?.toString() ?? '',
      caption: map['caption']?.toString() ?? '',
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'user_npm': userNpm,
      'author_name': authorName,
      'author_npm': authorNpm,
      'photo_path': photoPath,
      'caption': caption,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
