import 'package:flutter/material.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:identimate_test1/core/session_role.dart';
import 'package:identimate_test1/features/events/data/event_repository.dart';
import 'package:identimate_test1/features/events/domain/campus_event.dart';
import 'package:identimate_test1/features/events/domain/event_status.dart';
import 'package:identimate_test1/features/events/presentation/screens/event_detail_screen.dart';
import 'package:identimate_test1/features/events/presentation/screens/event_editor_screen.dart';
import 'package:identimate_test1/features/events/services/event_status_service.dart';
import 'package:identimate_test1/shared/models/app_user_session.dart';
import 'package:identimate_test1/shared/widgets/empty_state_view.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key, required this.session});

  final AppUserSession session;

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  final _repository = EventRepository();
  final _statusService = EventStatusService();

  List<CampusEvent> _events = [];
  bool _isLoading = true;
  EventStatus? _filter;

  bool get _isAdmin => widget.session.role == SessionRole.admin;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    final events = await _repository.getEvents();
    if (!mounted) return;
    setState(() {
      _events = events;
      _isLoading = false;
    });
  }

  Future<void> _openEditor({CampusEvent? event}) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EventEditorScreen(
          session: widget.session,
          initialEvent: event,
        ),
      ),
    );
    if (changed == true) {
      await _loadEvents();
    }
  }

  Future<void> _openDetail(CampusEvent event) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EventDetailScreen(
          session: widget.session,
          event: event,
        ),
      ),
    );
    if (changed == true) {
      await _loadEvents();
    }
  }

  List<CampusEvent> get _filteredEvents {
    if (_filter == null) return _events;
    return _events.where((event) => _statusService.getStatus(event) == _filter).toList();
  }

  int _countByStatus(EventStatus status) {
    return _events.where((event) => _statusService.getStatus(event) == status).length;
  }

  Color _statusColor(EventStatus status) {
    switch (status) {
      case EventStatus.upcoming:
        return AppPalette.textSecondary;
      case EventStatus.open:
        return AppPalette.success;
      case EventStatus.closed:
        return AppPalette.warning;
    }
  }

  String _formatDateTime(DateTime value) {
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(value.day)}/${two(value.month)}/${value.year} ${two(value.hour)}:${two(value.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final filteredEvents = _filteredEvents;

    return RefreshIndicator(
      onRefresh: _loadEvents,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Events',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isAdmin
                          ? 'Kelola event kampus, atur waktu, dan titik lokasi dari satu tempat.'
                          : 'Lihat event kampus aktif, status waktu, dan detail lokasi sebelum absensi dibuka.',
                      style: const TextStyle(
                        color: AppPalette.textSecondary,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (_isAdmin)
                IconButton(
                  tooltip: 'Tambah event',
                  onPressed: () => _openEditor(),
                  icon: const Icon(Icons.add_circle_outline),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _SummaryCard(
                  title: 'Total event',
                  value: '${_events.length}',
                  icon: Icons.event_note_outlined,
                  emphasize: true,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SummaryCard(
                  title: 'Sedang berlangsung',
                  value: '${_countByStatus(EventStatus.open)}',
                  icon: Icons.play_circle_outline,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _SummaryCard(
                  title: 'Akan datang',
                  value: '${_countByStatus(EventStatus.upcoming)}',
                  icon: Icons.upcoming_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SummaryCard(
                  title: 'Terkunci',
                  value: '${_countByStatus(EventStatus.closed)}',
                  icon: Icons.lock_clock_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _FilterChip(
                label: 'Semua',
                selected: _filter == null,
                onTap: () => setState(() => _filter = null),
              ),
              _FilterChip(
                label: 'Akan Datang',
                selected: _filter == EventStatus.upcoming,
                onTap: () => setState(() => _filter = EventStatus.upcoming),
              ),
              _FilterChip(
                label: 'Berlangsung',
                selected: _filter == EventStatus.open,
                onTap: () => setState(() => _filter = EventStatus.open),
              ),
              _FilterChip(
                label: 'Terkunci',
                selected: _filter == EventStatus.closed,
                onTap: () => setState(() => _filter = EventStatus.closed),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            const AppPanel(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if (filteredEvents.isEmpty)
            AppPanel(
              child: EmptyStateView(
                icon: Icons.event_busy_outlined,
                title: _events.isEmpty ? 'Belum ada event' : 'Tidak ada event untuk filter ini',
                subtitle: _events.isEmpty
                    ? _isAdmin
                        ? 'Buat event baru agar mahasiswa bisa melihat jadwal kegiatan dan lokasi pelaksanaannya.'
                        : 'Tunggu admin menyiapkan event terlebih dahulu.'
                    : 'Ganti filter atau refresh daftar untuk melihat event lainnya.',
              ),
            )
          else
            Column(
              children: [
                for (final event in filteredEvents)
                  _EventCard(
                    event: event,
                    statusLabel: _statusService.labelFor(event),
                    statusColor: _statusColor(_statusService.getStatus(event)),
                    schedule: '${_formatDateTime(event.startAt)} - ${_formatDateTime(event.endAt)}',
                    countdownLabel: _statusService.countdownLabel(event),
                    onTap: () => _openDetail(event),
                    onEdit: _isAdmin ? () => _openEditor(event: event) : null,
                  ),
              ],
            ),
          if (_isAdmin) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => _openEditor(),
              icon: const Icon(Icons.add_task),
              label: const Text('Buat event baru'),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    this.emphasize = false,
  });

  final String title;
  final String value;
  final IconData icon;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: emphasize ? AppPalette.accentSoft : AppPalette.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: (emphasize ? AppPalette.accent : AppPalette.surfaceSoft).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: emphasize ? AppPalette.accent : AppPalette.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppPalette.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppPalette.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppPalette.accent.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppPalette.accentSoft : AppPalette.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppPalette.textPrimary : AppPalette.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.event,
    required this.statusLabel,
    required this.statusColor,
    required this.schedule,
    required this.countdownLabel,
    required this.onTap,
    this.onEdit,
  });

  final CampusEvent event;
  final String statusLabel;
  final Color statusColor;
  final String schedule;
  final String countdownLabel;
  final VoidCallback onTap;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppPalette.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.title,
                          style: const TextStyle(
                            color: AppPalette.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          event.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppPalette.textSecondary,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: statusColor.withValues(alpha: 0.45)),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                schedule,
                style: const TextStyle(
                  color: AppPalette.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                countdownLabel,
                style: const TextStyle(
                  color: AppPalette.textMuted,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${event.latitude.toStringAsFixed(5)}, ${event.longitude.toStringAsFixed(5)} - radius ${event.radiusMeters.toStringAsFixed(0)} m',
                style: const TextStyle(
                  color: AppPalette.textMuted,
                ),
              ),
              if (onEdit != null) ...[
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
