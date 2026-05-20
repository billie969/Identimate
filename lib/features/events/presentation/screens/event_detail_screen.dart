import 'package:flutter/material.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:identimate_test1/core/session_role.dart';
import 'package:identimate_test1/features/attendance/presentation/screens/attendance_form_screen.dart';
import 'package:identimate_test1/features/events/data/event_repository.dart';
import 'package:identimate_test1/features/events/domain/campus_event.dart';
import 'package:identimate_test1/features/events/domain/event_status.dart';
import 'package:identimate_test1/features/events/presentation/screens/event_editor_screen.dart';
import 'package:identimate_test1/features/events/services/event_status_service.dart';
import 'package:identimate_test1/shared/models/app_user_session.dart';

class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({
    super.key,
    required this.session,
    required this.event,
  });

  final AppUserSession session;
  final CampusEvent event;

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  final _repository = EventRepository();
  final _statusService = EventStatusService();

  late CampusEvent _event;
  bool _isDeleting = false;

  bool get _isAdmin => widget.session.role == SessionRole.admin;

  @override
  void initState() {
    super.initState();
    _event = widget.event;
  }

  Future<void> _editEvent() async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EventEditorScreen(
          session: widget.session,
          initialEvent: _event,
        ),
      ),
    );
    if (updated != true || !mounted) return;

    final refreshedEvent = await _repository.getEventById(_event.id);
    if (refreshedEvent == null || !mounted) return;
    setState(() => _event = refreshedEvent);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Detail event telah diperbarui.')),
    );
  }

  Future<void> _deleteEvent() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Hapus event'),
          content: Text('Event "${_event.title}" akan dihapus dari daftar. Lanjutkan?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;
    setState(() => _isDeleting = true);
    await _repository.deleteEvent(_event.id);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  Future<void> _openAttendance() async {
    if (_isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Akun admin tidak mengirim absensi. Halaman ini hanya dipakai mahasiswa.',
          ),
        ),
      );
      return;
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => AttendanceFormScreen(
          session: widget.session,
          event: _event,
        ),
      ),
    );
  }

  String _formatDateTime(DateTime value) {
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(value.day)}/${two(value.month)}/${value.year} ${two(value.hour)}:${two(value.minute)}';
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

  @override
  Widget build(BuildContext context) {
    final status = _statusService.getStatus(_event);
    final statusColor = _statusColor(status);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Event'),
        actions: [
          if (_isAdmin)
            IconButton(
              tooltip: 'Edit event',
              onPressed: _editEvent,
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: AppBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFE03539),
                      Color(0xFF7F1318),
                    ],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _statusService.labelFor(_event),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _event.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _event.description,
                      style: const TextStyle(
                        color: Color(0xFFFFDDE0),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _statusService.countdownLabel(_event),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppSectionTitle(
                      title: 'Waktu Event',
                      subtitle: 'Status event berubah otomatis berdasarkan jam mulai dan jam selesai.',
                    ),
                    const SizedBox(height: 16),
                    _DetailRow(label: 'Mulai', value: _formatDateTime(_event.startAt)),
                    const SizedBox(height: 10),
                    _DetailRow(label: 'Selesai', value: _formatDateTime(_event.endAt)),
                    const SizedBox(height: 10),
                    _DetailRow(
                      label: 'Status',
                      value: _statusService.labelFor(_event),
                      valueColor: statusColor,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppSectionTitle(
                      title: 'Lokasi Event',
                      subtitle: 'Koordinat dan radius ini akan dipakai untuk validasi kehadiran pada fase absensi.',
                    ),
                    const SizedBox(height: 16),
                    _DetailRow(
                      label: 'Koordinat',
                      value:
                          '${_event.latitude.toStringAsFixed(5)}, ${_event.longitude.toStringAsFixed(5)}',
                    ),
                    const SizedBox(height: 10),
                    _DetailRow(
                      label: 'Radius valid',
                      value: '${_event.radiusMeters.toStringAsFixed(0)} meter',
                    ),
                    const SizedBox(height: 10),
                    _DetailRow(
                      label: 'Dibuat oleh',
                      value: _event.creatorName.isNotEmpty
                          ? '${_event.creatorName} (${_event.creatorNpm})'
                          : _event.creatorNpm,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppSectionTitle(
                      title: 'Panel Kehadiran',
                      subtitle: 'Tombol ini menyiapkan alur absensi berdasarkan status event.',
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppPalette.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Fitur yang aktif untuk event ini',
                            style: TextStyle(
                              color: AppPalette.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _FeatureBadge(
                                label: _event.photoProofEnabled ? 'Foto bukti' : 'Foto nonaktif',
                                active: _event.photoProofEnabled,
                              ),
                              _FeatureBadge(
                                label: _event.locationValidationEnabled ? 'Validasi lokasi' : 'Lokasi nonaktif',
                                active: _event.locationValidationEnabled,
                              ),
                              _FeatureBadge(
                                label: _event.allowHadir ? 'Hadir' : 'Hadir nonaktif',
                                active: _event.allowHadir,
                              ),
                              _FeatureBadge(
                                label: _event.allowIzin ? 'Izin' : 'Izin nonaktif',
                                active: _event.allowIzin,
                              ),
                              _FeatureBadge(
                                label: _event.allowSakit ? 'Sakit' : 'Sakit nonaktif',
                                active: _event.allowSakit,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                     FilledButton.icon(
                       onPressed: status == EventStatus.closed
                           ? null
                           : _openAttendance,
                       icon: const Icon(Icons.how_to_reg_outlined),
                       label: Text(
                         _isAdmin
                             ? 'Lihat aturan absensi'
                             : status == EventStatus.open
                                 ? 'Buka form absensi'
                                 : status == EventStatus.upcoming
                                     ? 'Lihat syarat absensi'
                                     : 'Event terkunci',
                       ),
                     ),
                  ],
                ),
              ),
              if (_isAdmin) ...[
                const SizedBox(height: 14),
                AppPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AppSectionTitle(
                        title: 'Aksi Admin',
                        subtitle: 'Admin dapat memperbarui atau menghapus event dari sini.',
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: _editEvent,
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit event'),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: _isDeleting ? null : _deleteEvent,
                        icon: _isDeleting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.delete_outline),
                        label: Text(_isDeleting ? 'Menghapus...' : 'Hapus event'),
                      ),
                    ],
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: const TextStyle(
              color: AppPalette.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: valueColor ?? AppPalette.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _FeatureBadge extends StatelessWidget {
  const _FeatureBadge({
    required this.label,
    required this.active,
  });

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: active
            ? AppPalette.accent.withValues(alpha: 0.12)
            : Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: active ? AppPalette.accentSoft : AppPalette.border,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: active ? AppPalette.textPrimary : AppPalette.textMuted,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
