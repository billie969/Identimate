import 'dart:convert';

import 'package:identimate_test1/core/app_database.dart';
import 'package:identimate_test1/features/events/domain/campus_event.dart';
import 'package:identimate_test1/shared/models/app_user_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EventRepository {
  EventRepository({AppDatabase? database}) : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<List<CampusEvent>> getEvents() async {
    await _migrateLegacyEventsIfNeeded();
    final rows = await _database.fetchEvents();
    return rows.map(CampusEvent.fromMap).toList();
  }

  Future<CampusEvent?> getEventById(String id) async {
    await _migrateLegacyEventsIfNeeded();
    final row = await _database.findEventById(id);
    if (row == null) return null;
    return CampusEvent.fromMap(row);
  }

  Future<void> saveEvent({
    required AppUserSession actor,
    required String title,
    required String description,
    required DateTime startAt,
    required DateTime endAt,
    required double latitude,
    required double longitude,
    required double radiusMeters,
    CampusEvent? existingEvent,
  }) async {
    final now = DateTime.now();
    final event = CampusEvent(
      id: existingEvent?.id ?? now.microsecondsSinceEpoch.toString(),
      title: title.trim(),
      description: description.trim(),
      latitude: latitude,
      longitude: longitude,
      radiusMeters: radiusMeters,
      startAt: startAt,
      endAt: endAt,
      creatorNpm: existingEvent?.creatorNpm ?? actor.npm,
      creatorName: existingEvent?.creatorName.isNotEmpty == true
          ? existingEvent!.creatorName
          : actor.name,
      photoProofEnabled: existingEvent?.photoProofEnabled ?? true,
      locationValidationEnabled: existingEvent?.locationValidationEnabled ?? true,
      allowHadir: existingEvent?.allowHadir ?? true,
      allowIzin: existingEvent?.allowIzin ?? true,
      allowSakit: existingEvent?.allowSakit ?? true,
      createdAt: existingEvent?.createdAt ?? now,
    );

    await _database.upsertEvent(
      id: event.id,
      name: event.title,
      startTime: event.startAt.toIso8601String(),
      endTime: event.endAt.toIso8601String(),
      lat: event.latitude,
      lng: event.longitude,
      radius: event.radiusMeters,
      creator: event.creatorNpm,
      featuresJson: event.toDatabaseMap()['features_json']?.toString() ?? '{}',
      createdAt: event.createdAt.toIso8601String(),
    );
  }

  Future<void> deleteEvent(String eventId) {
    return _database.deleteEventById(eventId);
  }

  Future<void> _migrateLegacyEventsIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    final legacyRows = prefs.getStringList('attendance_events') ?? const <String>[];
    if (legacyRows.isEmpty) return;

    for (final raw in legacyRows) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is! Map) {
          continue;
        }

        final eventMap = Map<String, dynamic>.from(decoded);
        final features = eventMap['features'];
        final featureMap =
            features is Map ? Map<String, dynamic>.from(features) : <String, dynamic>{};

        final event = CampusEvent(
          id: eventMap['id']?.toString() ?? DateTime.now().microsecondsSinceEpoch.toString(),
          title: eventMap['name']?.toString() ?? 'Event',
          description: eventMap['description']?.toString() ?? '',
          latitude: (eventMap['lat'] as num?)?.toDouble() ?? 0,
          longitude: (eventMap['lng'] as num?)?.toDouble() ?? 0,
          radiusMeters: (eventMap['radius'] as num?)?.toDouble() ?? 200,
          startAt: DateTime.tryParse(eventMap['start']?.toString() ?? '') ?? DateTime.now(),
          endAt: DateTime.tryParse(eventMap['end']?.toString() ?? '') ?? DateTime.now(),
          creatorNpm: eventMap['creator']?.toString() ?? '',
          creatorName: eventMap['creatorName']?.toString() ?? '',
          photoProofEnabled: featureMap['photoProof'] as bool? ?? true,
          locationValidationEnabled: featureMap['locationCheck'] as bool? ?? true,
          allowHadir: featureMap['hadir'] as bool? ?? true,
          allowIzin: featureMap['izin'] as bool? ?? true,
          allowSakit: featureMap['sakit'] as bool? ?? true,
          createdAt: DateTime.tryParse(eventMap['createdAt']?.toString() ?? '') ?? DateTime.now(),
        );

        await _database.upsertEvent(
          id: event.id,
          name: event.title,
          startTime: event.startAt.toIso8601String(),
          endTime: event.endAt.toIso8601String(),
          lat: event.latitude,
          lng: event.longitude,
          radius: event.radiusMeters,
          creator: event.creatorNpm,
          featuresJson: event.toDatabaseMap()['features_json']?.toString() ?? '{}',
          createdAt: event.createdAt.toIso8601String(),
        );
      } catch (_) {
        continue;
      }
    }
  }
}
