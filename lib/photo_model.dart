import 'dart:convert';

class PhotoModel {
  final String path;
  final DateTime date;
  final String name;
  final String npm;

  PhotoModel({
    required this.path,
    required this.date,
    this.name = '',
    this.npm = '',
  });

  factory PhotoModel.fromPath(String path) {
    final fileName = path.split(RegExp(r'[\\/]')).last;
    final parsedDate = _extractDate(fileName);

    return PhotoModel(
      path: path,
      date: parsedDate ?? DateTime.now(),
    );
  }

  PhotoModel copyWith({
    String? path,
    DateTime? date,
    String? name,
    String? npm,
  }) {
    return PhotoModel(
      path: path ?? this.path,
      date: date ?? this.date,
      name: name ?? this.name,
      npm: npm ?? this.npm,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'path': path,
      'date': date.toIso8601String(),
      'name': name,
      'npm': npm,
    };
  }

  String toJson() => jsonEncode(toMap());

  factory PhotoModel.fromMap(Map<String, dynamic> map) {
    return PhotoModel(
      path: (map['path'] ?? '').toString(),
      date: DateTime.tryParse((map['date'] ?? '').toString()) ?? DateTime.now(),
      name: (map['name'] ?? '').toString(),
      npm: (map['npm'] ?? '').toString(),
    );
  }

  factory PhotoModel.fromJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return PhotoModel.fromMap(decoded);
      }
      if (decoded is Map) {
        return PhotoModel.fromMap(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      // Backward compatibility untuk format lama: hanya path.
    }

    return PhotoModel.fromPath(raw);
  }

  static DateTime? _extractDate(String fileName) {
    final noExt = fileName.split('.').first;

    final isoMatch = RegExp(r'(\d{4}-\d{2}-\d{2})').firstMatch(noExt);
    if (isoMatch != null) {
      return DateTime.tryParse(isoMatch.group(1)!);
    }

    final compactMatch = RegExp(r'(\d{8})').firstMatch(noExt);
    if (compactMatch != null) {
      final raw = compactMatch.group(1)!;
      final yyyy = raw.substring(0, 4);
      final mm = raw.substring(4, 6);
      final dd = raw.substring(6, 8);
      return DateTime.tryParse('$yyyy-$mm-$dd');
    }

    final parts = noExt.split('_');
    for (final part in parts) {
      final date = DateTime.tryParse(part);
      if (date != null) return date;
    }

    return null;
  }
}
