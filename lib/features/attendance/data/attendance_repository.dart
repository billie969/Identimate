import 'dart:convert';

import 'package:identimate_test1/core/app_database.dart';
import 'package:identimate_test1/features/attendance/domain/attendance_record.dart';
import 'package:identimate_test1/features/attendance/domain/attendance_status.dart';
import 'package:identimate_test1/features/events/domain/campus_event.dart';
import 'package:identimate_test1/shared/models/app_user_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AttendanceException implements Exception {
  const AttendanceException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AttendanceRepository {
  AttendanceRepository({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  static bool _migrationCompleted = false;

  Future<List<AttendanceRecord>> getAttendanceHistory(String userNpm) async {
    await _migrateLegacyAttendanceIfNeeded();
    final rows = await _database.fetchAttendanceByNim(userNpm);
    return rows.map(AttendanceRecord.fromMap).toList();
  }

  Future<AttendanceRecord?> getAttendanceForEvent({
    required String eventId,
    required String userNpm,
  }) async {
    await _migrateLegacyAttendanceIfNeeded();
    final row = await _database.findAttendanceByEventAndNim(
      eventId: eventId,
      nim: userNpm,
    );
    if (row == null) return null;
    return AttendanceRecord.fromMap(row);
  }

  Future<AttendanceRecord> submitAttendance({
    required AppUserSession session,
    required CampusEvent event,
    required AttendanceStatus status,
    required String locationLabel,
    required String note,
    String evidencePhotoPath = '',
    double? latitude,
    double? longitude,
    double? distanceMeters,
  }) async {
    await _migrateLegacyAttendanceIfNeeded();

    final existing = await getAttendanceForEvent(
      eventId: event.id,
      userNpm: session.npm,
    );
    if (existing != null) {
      throw const AttendanceException(
        'Absensi untuk event ini sudah pernah dikirim oleh akun aktif.',
      );
    }

    final now = DateTime.now();
    await _database.insertAttendanceRecord(
      eventId: event.id,
      eventName: event.title,
      status: status.label,
      nim: session.npm,
      name: session.name,
      time: now.toIso8601String(),
      location: locationLabel,
      distanceMeter: distanceMeters == null
          ? '-'
          : distanceMeters.toStringAsFixed(1),
      proofPath: evidencePhotoPath,
      reason: note,
      eventWindow:
          '${event.startAt.toIso8601String()}|${event.endAt.toIso8601String()}',
      latitude: latitude,
      longitude: longitude,
      submittedAt: now.toIso8601String(),
    );

    return (await getAttendanceForEvent(eventId: event.id, userNpm: session.npm))!;
  }

  Future<void> _migrateLegacyAttendanceIfNeeded() async {
    if (_migrationCompleted) return;

    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where(
      (key) => key.startsWith('attendance_') && key != 'attendance_events',
    );

    for (final key in keys) {
      final nim = key.replaceFirst('attendance_', '').trim();
      if (nim.isEmpty) continue;

      final rawList = prefs.getStringList(key) ?? const <String>[];
      for (final raw in rawList.reversed) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is! Map) continue;

          final map = Map<String, dynamic>.from(decoded);
          final eventId = map['eventId']?.toString() ?? '';
          if (eventId.isEmpty) continue;

          final existing = await _database.findAttendanceByEventAndNim(
            eventId: eventId,
            nim: nim,
          );
          if (existing != null) continue;

          final coordinate = _parseLegacyCoordinate(map['location']?.toString());
          await _database.insertAttendanceRecord(
            eventId: eventId,
            eventName: map['event']?.toString() ?? 'Event',
            status: map['status']?.toString() ?? AttendanceStatus.hadir.label,
            nim: map['nim']?.toString() ?? nim,
            name: map['name']?.toString() ?? 'Mahasiswa',
            time:
                map['time']?.toString() ?? DateTime.now().toIso8601String(),
            location: map['location']?.toString() ?? '-',
            distanceMeter: map['distanceMeter']?.toString() ?? '-',
            proofPath: map['proofPath']?.toString() ?? '',
            reason: map['reason']?.toString() ?? '',
            eventWindow: map['eventWindow']?.toString() ?? '-',
            latitude: coordinate?.$1,
            longitude: coordinate?.$2,
            submittedAt: map['time']?.toString(),
          );
        } catch (_) {
          continue;
        }
      }
    }

    _migrationCompleted = true;
  }

  (double, double)? _parseLegacyCoordinate(String? raw) {
    if (raw == null || raw.trim().isEmpty || raw.trim() == '-') {
      return null;
    }

    final parts = raw.split(',');
    if (parts.length != 2) {
      return null;
    }

    final latitude = double.tryParse(parts[0].trim());
    final longitude = double.tryParse(parts[1].trim());
    if (latitude == null || longitude == null) {
      return null;
    }

    return (latitude, longitude);
  }
}
