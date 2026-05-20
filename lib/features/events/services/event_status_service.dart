import 'package:identimate_test1/features/events/domain/campus_event.dart';
import 'package:identimate_test1/features/events/domain/event_status.dart';

class EventStatusService {
  EventStatus getStatus(CampusEvent event, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    if (reference.isBefore(event.startAt)) {
      return EventStatus.upcoming;
    }
    if (reference.isAfter(event.endAt)) {
      return EventStatus.closed;
    }
    return EventStatus.open;
  }

  String labelFor(CampusEvent event, {DateTime? now}) {
    switch (getStatus(event, now: now)) {
      case EventStatus.upcoming:
        return 'Akan Datang';
      case EventStatus.open:
        return 'Sedang Berlangsung';
      case EventStatus.closed:
        return 'Terkunci';
    }
  }

  String countdownLabel(CampusEvent event, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final status = getStatus(event, now: reference);
    late final Duration delta;

    if (status == EventStatus.upcoming) {
      delta = event.startAt.difference(reference);
      return 'Mulai dalam ${_humanize(delta)}';
    }
    if (status == EventStatus.open) {
      delta = event.endAt.difference(reference);
      return 'Berakhir dalam ${_humanize(delta)}';
    }
    delta = reference.difference(event.endAt);
    return 'Ditutup ${_humanize(delta)} lalu';
  }

  String _humanize(Duration duration) {
    if (duration.inMinutes < 60) {
      return '${duration.inMinutes.abs()} menit';
    }
    if (duration.inHours < 24) {
      return '${duration.inHours.abs()} jam';
    }
    return '${duration.inDays.abs()} hari';
  }
}
