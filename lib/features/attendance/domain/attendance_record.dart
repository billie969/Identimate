import 'package:identimate_test1/features/attendance/domain/attendance_status.dart';

class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.eventId,
    required this.eventName,
    required this.status,
    required this.userNpm,
    required this.userName,
    required this.submittedAt,
    required this.locationLabel,
    required this.distanceMeters,
    required this.evidencePhotoPath,
    required this.latitude,
    required this.longitude,
    required this.note,
    required this.eventWindow,
  });

  final int id;
  final String eventId;
  final String eventName;
  final AttendanceStatus status;
  final String userNpm;
  final String userName;
  final DateTime submittedAt;
  final String locationLabel;
  final double? distanceMeters;
  final String evidencePhotoPath;
  final double? latitude;
  final double? longitude;
  final String note;
  final String eventWindow;

  bool get hasEvidencePhoto => evidencePhotoPath.trim().isNotEmpty;
  bool get hasNote => note.trim().isNotEmpty;

  factory AttendanceRecord.fromMap(Map<String, dynamic> map) {
    final rawStatus = map['status']?.toString() ?? '';
    final submittedAtRaw =
        map['submitted_at']?.toString() ??
        map['time']?.toString() ??
        DateTime.now().toIso8601String();

    return AttendanceRecord(
      id: map['id'] is int ? map['id'] as int : int.tryParse('${map['id']}') ?? 0,
      eventId: map['event_id']?.toString() ?? '',
      eventName: map['event_name']?.toString() ?? '',
      status: AttendanceStatus.fromLabel(rawStatus) ?? AttendanceStatus.hadir,
      userNpm: map['nim']?.toString() ?? '',
      userName: map['name']?.toString() ?? '',
      submittedAt: DateTime.tryParse(submittedAtRaw) ?? DateTime.now(),
      locationLabel: map['location']?.toString() ?? '-',
      distanceMeters: _parseDouble(map['distance_meter']),
      evidencePhotoPath: map['proof_path']?.toString() ?? '',
      latitude: _parseDouble(map['latitude']),
      longitude: _parseDouble(map['longitude']),
      note: map['reason']?.toString() ?? '',
      eventWindow: map['event_window']?.toString() ?? '-',
    );
  }

  static double? _parseDouble(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();

    final normalized = value.toString().trim();
    if (normalized.isEmpty || normalized == '-') {
      return null;
    }

    return double.tryParse(normalized);
  }
}
