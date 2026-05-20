import 'dart:convert';

class CampusEvent {
  const CampusEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    required this.startAt,
    required this.endAt,
    required this.creatorNpm,
    required this.creatorName,
    required this.photoProofEnabled,
    required this.locationValidationEnabled,
    required this.allowHadir,
    required this.allowIzin,
    required this.allowSakit,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String description;
  final double latitude;
  final double longitude;
  final double radiusMeters;
  final DateTime startAt;
  final DateTime endAt;
  final String creatorNpm;
  final String creatorName;
  final bool photoProofEnabled;
  final bool locationValidationEnabled;
  final bool allowHadir;
  final bool allowIzin;
  final bool allowSakit;
  final DateTime createdAt;

  factory CampusEvent.fromMap(Map<String, dynamic> map) {
    final decodedFeatures = _decodeFeatures(map['features_json']?.toString() ?? '');

    return CampusEvent(
      id: map['id']?.toString() ?? '',
      title: map['name']?.toString() ?? '',
      description: decodedFeatures['description']?.toString() ?? '',
      latitude: (map['lat'] as num?)?.toDouble() ?? 0,
      longitude: (map['lng'] as num?)?.toDouble() ?? 0,
      radiusMeters: (map['radius'] as num?)?.toDouble() ?? 0,
      startAt: DateTime.tryParse(map['start_time']?.toString() ?? '') ?? DateTime.now(),
      endAt: DateTime.tryParse(map['end_time']?.toString() ?? '') ?? DateTime.now(),
      creatorNpm: map['creator']?.toString() ?? '',
      creatorName: decodedFeatures['creatorName']?.toString() ?? '',
      photoProofEnabled: decodedFeatures['photoProof'] as bool? ?? true,
      locationValidationEnabled: decodedFeatures['locationCheck'] as bool? ?? true,
      allowHadir: decodedFeatures['hadir'] as bool? ?? true,
      allowIzin: decodedFeatures['izin'] as bool? ?? true,
      allowSakit: decodedFeatures['sakit'] as bool? ?? true,
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Map<String, Object?> toDatabaseMap() {
    return {
      'id': id,
      'name': title,
      'start_time': startAt.toIso8601String(),
      'end_time': endAt.toIso8601String(),
      'lat': latitude,
      'lng': longitude,
      'radius': radiusMeters,
      'creator': creatorNpm,
      'features_json': jsonEncode({
        'description': description,
        'creatorName': creatorName,
        'photoProof': photoProofEnabled,
        'locationCheck': locationValidationEnabled,
        'hadir': allowHadir,
        'izin': allowIzin,
        'sakit': allowSakit,
      }),
      'created_at': createdAt.toIso8601String(),
    };
  }

  CampusEvent copyWith({
    String? id,
    String? title,
    String? description,
    double? latitude,
    double? longitude,
    double? radiusMeters,
    DateTime? startAt,
    DateTime? endAt,
    String? creatorNpm,
    String? creatorName,
    bool? photoProofEnabled,
    bool? locationValidationEnabled,
    bool? allowHadir,
    bool? allowIzin,
    bool? allowSakit,
    DateTime? createdAt,
  }) {
    return CampusEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      creatorNpm: creatorNpm ?? this.creatorNpm,
      creatorName: creatorName ?? this.creatorName,
      photoProofEnabled: photoProofEnabled ?? this.photoProofEnabled,
      locationValidationEnabled:
          locationValidationEnabled ?? this.locationValidationEnabled,
      allowHadir: allowHadir ?? this.allowHadir,
      allowIzin: allowIzin ?? this.allowIzin,
      allowSakit: allowSakit ?? this.allowSakit,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static Map<String, dynamic> _decodeFeatures(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {
      return <String, dynamic>{};
    }
    return <String, dynamic>{};
  }
}
