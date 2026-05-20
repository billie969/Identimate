import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:identimate_test1/core/services/location_service.dart';
import 'package:identimate_test1/core/session_role.dart';
import 'package:identimate_test1/features/attendance/data/attendance_repository.dart';
import 'package:identimate_test1/features/attendance/domain/attendance_record.dart';
import 'package:identimate_test1/features/attendance/domain/attendance_status.dart';
import 'package:identimate_test1/features/attendance/presentation/screens/location_permission_screen.dart';
import 'package:identimate_test1/features/events/domain/campus_event.dart';
import 'package:identimate_test1/features/events/domain/event_status.dart';
import 'package:identimate_test1/features/events/services/event_status_service.dart';
import 'package:identimate_test1/photo_model.dart';
import 'package:identimate_test1/screen/camera_screen.dart';
import 'package:identimate_test1/shared/models/app_user_session.dart';
import 'package:identimate_test1/shared/widgets/app_page_scaffold.dart';

class AttendanceFormScreen extends StatefulWidget {
  const AttendanceFormScreen({
    super.key,
    required this.session,
    required this.event,
  });

  final AppUserSession session;
  final CampusEvent event;

  @override
  State<AttendanceFormScreen> createState() => _AttendanceFormScreenState();
}

class _AttendanceFormScreenState extends State<AttendanceFormScreen> {
  final _attendanceRepository = AttendanceRepository();
  final _statusService = EventStatusService();
  final _locationService = LocationService();
  final _reasonController = TextEditingController();

  AttendanceStatus? _selectedStatus;
  AttendanceRecord? _existingRecord;
  LocationSnapshot? _locationSnapshot;
  String? _proofPath;
  double? _distanceMeters;
  bool? _isInsideRadius;
  bool _isLoading = true;
  bool _isResolvingLocation = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  bool get _isAdmin => widget.session.role == SessionRole.admin;

  bool get _requiresReason =>
      _selectedStatus == AttendanceStatus.izin ||
      _selectedStatus == AttendanceStatus.sakit;

  bool get _requiresPhoto =>
      _selectedStatus == AttendanceStatus.hadir &&
      widget.event.photoProofEnabled;

  bool get _requiresLocation =>
      _selectedStatus == AttendanceStatus.hadir &&
      widget.event.locationValidationEnabled;

  @override
  void initState() {
    super.initState();
    _selectedStatus = _defaultStatus();
    _bootstrap();
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  AttendanceStatus? _defaultStatus() {
    if (widget.event.allowHadir) return AttendanceStatus.hadir;
    if (widget.event.allowIzin) return AttendanceStatus.izin;
    if (widget.event.allowSakit) return AttendanceStatus.sakit;
    return null;
  }

  Future<void> _bootstrap() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final record = await _attendanceRepository.getAttendanceForEvent(
        eventId: widget.event.id,
        userNpm: widget.session.npm,
      );

      LocationSnapshot? snapshot;
      if (record == null && !_isAdmin) {
        snapshot = await _locationService.getCurrentLocation(
          requestPermission: false,
        );
      }

      if (!mounted) return;
      setState(() {
        _existingRecord = record;
        _locationSnapshot = snapshot;
        _distanceMeters = record?.distanceMeters;
        _isInsideRadius = record == null
            ? null
            : record.distanceMeters != null
            ? record.distanceMeters! <= widget.event.radiusMeters
            : null;
        _isLoading = false;
      });

      if (snapshot?.position != null) {
        _updateDistance(snapshot!.position!);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = '$error';
        _isLoading = false;
      });
    }
  }

  Future<void> _refreshLocation({
    bool requestPermission = true,
  }) async {
    setState(() => _isResolvingLocation = true);
    final snapshot = await _locationService.getCurrentLocation(
      requestPermission: requestPermission,
    );
    if (!mounted) return;

    setState(() {
      _locationSnapshot = snapshot;
      _isResolvingLocation = false;
    });

    final position = snapshot.position;
    if (position != null) {
      _updateDistance(position);
      return;
    }

    setState(() {
      _distanceMeters = null;
      _isInsideRadius = null;
    });
  }

  void _updateDistance(Position position) {
    final distance = _locationService.distanceBetween(
      startLatitude: position.latitude,
      startLongitude: position.longitude,
      endLatitude: widget.event.latitude,
      endLongitude: widget.event.longitude,
    );

    if (!mounted) return;
    setState(() {
      _distanceMeters = distance;
      _isInsideRadius = distance <= widget.event.radiusMeters;
    });
  }

  Future<void> _openPermissionHelper() async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const LocationPermissionScreen(),
      ),
    );

    if (updated == true) {
      await _refreshLocation(requestPermission: false);
    }
  }

  Future<void> _captureProof() async {
    final result = await Navigator.of(context).push<PhotoModel>(
      MaterialPageRoute(builder: (_) => const CameraScreen()),
    );
    if (result == null || !mounted) return;

    setState(() => _proofPath = result.path);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Foto bukti siap dipakai untuk absensi.')),
    );
  }

  Future<void> _submitAttendance() async {
    final status = _selectedStatus;
    if (status == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih status absensi terlebih dahulu.')),
      );
      return;
    }

    final eventStatus = _statusService.getStatus(widget.event);
    if (eventStatus == EventStatus.upcoming) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Event belum dimulai. Absensi dibuka saat event aktif.'),
        ),
      );
      return;
    }

    if (eventStatus == EventStatus.closed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Event sudah berakhir dan absensi telah dikunci.'),
        ),
      );
      return;
    }

    if (_requiresReason && _reasonController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Alasan ${status.label.toLowerCase()} wajib diisi.'),
        ),
      );
      return;
    }

    if (_requiresLocation) {
      final snapshot = _locationSnapshot;
      if (snapshot?.position == null) {
        await _refreshLocation();
      }

      if (_locationSnapshot?.position == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lokasi live wajib aktif untuk status hadir.'),
          ),
        );
        return;
      }

      if ((_distanceMeters ?? double.infinity) > widget.event.radiusMeters) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Jarak kamu ${_distanceMeters?.toStringAsFixed(1) ?? '-'} meter. Ini melebihi radius ${widget.event.radiusMeters.toStringAsFixed(0)} meter.',
            ),
          ),
        );
        return;
      }
    }

    if (!mounted) return;
    if (_requiresPhoto && (_proofPath == null || _proofPath!.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto bukti wajib diambil untuk status hadir.'),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final position = _locationSnapshot?.position;
      final record = await _attendanceRepository.submitAttendance(
        session: widget.session,
        event: widget.event,
        status: status,
        locationLabel: position == null
            ? '-'
            : _locationService.formatCoordinates(position),
        note: _reasonController.text.trim(),
        evidencePhotoPath: _proofPath ?? '',
        latitude: position?.latitude,
        longitude: position?.longitude,
        distanceMeters: _requiresLocation ? _distanceMeters : null,
      );

      if (!mounted) return;
      setState(() {
        _existingRecord = record;
        _isSubmitting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Absensi ${record.status.label.toLowerCase()} berhasil disimpan.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error')),
      );
    }
  }

  Color _statusColor(AttendanceStatus status) {
    switch (status) {
      case AttendanceStatus.hadir:
        return AppPalette.success;
      case AttendanceStatus.izin:
        return AppPalette.textSecondary;
      case AttendanceStatus.sakit:
        return AppPalette.warning;
    }
  }

  String _eventStatusCaption(EventStatus status) {
    switch (status) {
      case EventStatus.upcoming:
        return 'Event belum dibuka. Kamu sudah bisa cek syarat absensi dari sekarang.';
      case EventStatus.open:
        return 'Event sedang berlangsung. Validasi waktu, lokasi, dan bukti sudah aktif.';
      case EventStatus.closed:
        return 'Event sudah selesai. Submit baru otomatis ditolak.';
    }
  }

  String _formatDateTime(DateTime value) {
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(value.day)}/${two(value.month)}/${value.year} ${two(value.hour)}:${two(value.minute)}';
  }

  String _formatEventWindow(String raw) {
    if (raw.contains('|')) {
      final parts = raw.split('|');
      if (parts.length == 2) {
        final start = DateTime.tryParse(parts.first);
        final end = DateTime.tryParse(parts.last);
        if (start != null && end != null) {
          return '${_formatDateTime(start)} - ${_formatDateTime(end)}';
        }
      }
    }

    return raw;
  }

  String _locationTitle() {
    final snapshot = _locationSnapshot;
    if (_isResolvingLocation) return 'Sedang memeriksa GPS...';
    if (snapshot == null) return 'Lokasi belum dicek';
    return snapshot.message;
  }

  String _locationSubtitle() {
    final position = _locationSnapshot?.position;
    if (position != null) {
      final distanceLabel = _distanceMeters == null
          ? 'Jarak belum dihitung'
          : 'Jarak ke titik event ${_distanceMeters!.toStringAsFixed(1)} meter';
      return '${_locationService.formatCoordinates(position)}\n$distanceLabel';
    }

    if (_requiresLocation) {
      return 'Status hadir membutuhkan GPS live di dalam radius event.';
    }

    return 'Lokasi tetap ditampilkan agar bukti absensi lebih lengkap.';
  }

  Future<void> _showPhotoPreview(String imagePath) async {
    await showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          child: Image.file(
            File(imagePath),
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Foto bukti tidak dapat ditampilkan.'),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final eventStatus = _statusService.getStatus(widget.event);

    return AppPageScaffold(
      appBar: AppBar(title: const Text('Form Absensi')),
      child: _isLoading
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppHeroBanner(
                  title: widget.event.title,
                  subtitle: _eventStatusCaption(eventStatus),
                  icon: Icons.fact_check_outlined,
                  actions: [
                    AppMetricChip(
                      icon: Icons.schedule_outlined,
                      label: 'Status',
                      value: _statusService.labelFor(widget.event),
                    ),
                    AppMetricChip(
                      icon: Icons.radio_button_checked_outlined,
                      label: 'Radius',
                      value: '${widget.event.radiusMeters.toStringAsFixed(0)} m',
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                AppPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppSectionTitle(
                        title: 'Detail Validasi',
                        subtitle:
                            'Absensi diperiksa berdasarkan rentang waktu event, radius lokasi, dan bukti yang diperlukan.',
                      ),
                      const SizedBox(height: 16),
                      _DetailRow(
                        label: 'Jadwal',
                        value:
                            '${_formatDateTime(widget.event.startAt)} - ${_formatDateTime(widget.event.endAt)}',
                      ),
                      const SizedBox(height: 10),
                      _DetailRow(
                        label: 'Titik event',
                        value:
                            '${widget.event.latitude.toStringAsFixed(5)}, ${widget.event.longitude.toStringAsFixed(5)}',
                      ),
                      const SizedBox(height: 10),
                      _DetailRow(
                        label: 'Foto bukti',
                        value: widget.event.photoProofEnabled
                            ? 'Wajib untuk status hadir'
                            : 'Tidak diwajibkan',
                      ),
                      const SizedBox(height: 10),
                      _DetailRow(
                        label: 'Lokasi live',
                        value: widget.event.locationValidationEnabled
                            ? 'Dicek untuk status hadir'
                            : 'Tidak diwajibkan',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (_errorMessage != null)
                  AppPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const AppSectionTitle(
                          title: 'Data Gagal Dimuat',
                          subtitle:
                              'Coba muat ulang supaya riwayat absensi event ini bisa dibaca dengan benar.',
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage!,
                          style: const TextStyle(color: AppPalette.textSecondary),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _bootstrap,
                          icon: const Icon(Icons.refresh_outlined),
                          label: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  )
                else if (_isAdmin)
                  const AppPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppSectionTitle(
                          title: 'Mode Admin',
                          subtitle:
                              'Akun admin tidak mengirim absensi. Halaman ini hanya menampilkan aturan yang akan dipakai mahasiswa.',
                        ),
                      ],
                    ),
                  )
                else if (_existingRecord != null)
                  _SubmittedRecordPanel(
                    record: _existingRecord!,
                    statusColor: _statusColor(_existingRecord!.status),
                    eventWindow: _formatEventWindow(_existingRecord!.eventWindow),
                    onPreviewPhoto: _existingRecord!.hasEvidencePhoto
                        ? () {
                            _showPhotoPreview(_existingRecord!.evidencePhotoPath);
                          }
                        : null,
                    formatDateTime: _formatDateTime,
                  )
                else ...[
                  AppPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const AppSectionTitle(
                          title: 'Status Kehadiran',
                          subtitle:
                              'Pilih hanya status yang memang diizinkan oleh pengaturan event.',
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            if (widget.event.allowHadir)
                              _StatusChip(
                                label: AttendanceStatus.hadir.label,
                                selected:
                                    _selectedStatus == AttendanceStatus.hadir,
                                color: _statusColor(AttendanceStatus.hadir),
                                onTap: () {
                                  setState(() {
                                    _selectedStatus = AttendanceStatus.hadir;
                                  });
                                  if (_locationSnapshot?.position == null) {
                                    _refreshLocation(requestPermission: false);
                                  }
                                },
                              ),
                            if (widget.event.allowIzin)
                              _StatusChip(
                                label: AttendanceStatus.izin.label,
                                selected:
                                    _selectedStatus == AttendanceStatus.izin,
                                color: _statusColor(AttendanceStatus.izin),
                                onTap: () {
                                  setState(() {
                                    _selectedStatus = AttendanceStatus.izin;
                                  });
                                },
                              ),
                            if (widget.event.allowSakit)
                              _StatusChip(
                                label: AttendanceStatus.sakit.label,
                                selected:
                                    _selectedStatus == AttendanceStatus.sakit,
                                color: _statusColor(AttendanceStatus.sakit),
                                onTap: () {
                                  setState(() {
                                    _selectedStatus = AttendanceStatus.sakit;
                                  });
                                },
                              ),
                          ],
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
                          title: 'Status GPS dan Radius',
                          subtitle:
                              'Lokasi live dipakai untuk memastikan kehadiran benar-benar berada di area event.',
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
                              Text(
                                _locationTitle(),
                                style: const TextStyle(
                                  color: AppPalette.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _locationSubtitle(),
                                style: const TextStyle(
                                  color: AppPalette.textSecondary,
                                  height: 1.5,
                                ),
                              ),
                              if (_requiresLocation &&
                                  _isInsideRadius != null) ...[
                                const SizedBox(height: 10),
                                Text(
                                  _isInsideRadius == true
                                      ? 'Posisi berada di dalam radius event.'
                                      : 'Posisi masih di luar radius event.',
                                  style: TextStyle(
                                    color: _isInsideRadius == true
                                        ? AppPalette.success
                                        : AppPalette.warning,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  FilledButton.icon(
                                    onPressed: _isResolvingLocation
                                        ? null
                                        : () => _refreshLocation(),
                                    icon: _isResolvingLocation
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(Icons.my_location_outlined),
                                    label: Text(
                                      _isResolvingLocation
                                          ? 'Memeriksa...'
                                          : 'Refresh lokasi',
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: _openPermissionHelper,
                                    icon: const Icon(
                                      Icons.settings_outlined,
                                    ),
                                    label: const Text('Atur izin lokasi'),
                                  ),
                                ],
                              ),
                            ],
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
                          title: 'Bukti dan Catatan',
                          subtitle:
                              'Foto bukti dipakai untuk hadir, sedangkan izin dan sakit wajib disertai alasan.',
                        ),
                        const SizedBox(height: 16),
                        if (_requiresReason)
                          TextField(
                            controller: _reasonController,
                            maxLines: 3,
                            style: const TextStyle(
                              color: AppPalette.textPrimary,
                            ),
                            decoration: InputDecoration(
                              labelText:
                                  'Alasan ${_selectedStatus?.label.toLowerCase() ?? ''}',
                              alignLabelWithHint: true,
                              prefixIcon: const Icon(Icons.notes_outlined),
                            ),
                          ),
                        if (_requiresReason) const SizedBox(height: 14),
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
                              Text(
                                _requiresPhoto
                                    ? 'Foto bukti wajib disiapkan'
                                    : 'Foto bukti opsional',
                                style: const TextStyle(
                                  color: AppPalette.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _proofPath == null
                                    ? 'Belum ada foto bukti yang diambil.'
                                    : 'Foto bukti sudah tersimpan sementara dan siap dikirim.',
                                style: const TextStyle(
                                  color: AppPalette.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  FilledButton.icon(
                                    onPressed: _captureProof,
                                    icon: const Icon(
                                      Icons.photo_camera_outlined,
                                    ),
                                    label: Text(
                                      _proofPath == null
                                          ? 'Ambil foto bukti'
                                          : 'Ambil ulang foto',
                                    ),
                                  ),
                                  if (_proofPath != null)
                                    OutlinedButton.icon(
                                      onPressed: () => _showPhotoPreview(
                                        _proofPath!,
                                      ),
                                      icon: const Icon(Icons.image_outlined),
                                      label: const Text('Lihat foto'),
                                    ),
                                ],
                              ),
                              if (_proofPath != null) ...[
                                const SizedBox(height: 14),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: Image.file(
                                    File(_proofPath!),
                                    height: 190,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (context, error, stackTrace) {
                                      return Container(
                                        height: 120,
                                        alignment: Alignment.center,
                                        color: AppPalette.surfaceSoft,
                                        child: const Text(
                                          'Foto bukti tidak dapat ditampilkan.',
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _isSubmitting ? null : _submitAttendance,
                          icon: _isSubmitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.how_to_reg_outlined),
                          label: Text(
                            _isSubmitting
                                ? 'Menyimpan...'
                                : 'Kirim absensi',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 104,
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
            style: const TextStyle(
              color: AppPalette.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.16) : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? color : AppPalette.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? color : AppPalette.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _SubmittedRecordPanel extends StatelessWidget {
  const _SubmittedRecordPanel({
    required this.record,
    required this.statusColor,
    required this.eventWindow,
    required this.formatDateTime,
    this.onPreviewPhoto,
  });

  final AttendanceRecord record;
  final Color statusColor;
  final String eventWindow;
  final String Function(DateTime value) formatDateTime;
  final VoidCallback? onPreviewPhoto;

  @override
  Widget build(BuildContext context) {
    return AppPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppSectionTitle(
            title: 'Absensi Sudah Terkirim',
            subtitle:
                'Rule satu user satu event sudah aktif, jadi submit ulang otomatis ditutup.',
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  record.eventName,
                  style: const TextStyle(
                    color: AppPalette.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  record.status.label,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Waktu kirim: ${formatDateTime(record.submittedAt)}',
            style: const TextStyle(color: AppPalette.textSecondary),
          ),
          Text(
            'Jadwal event: $eventWindow',
            style: const TextStyle(color: AppPalette.textSecondary),
          ),
          Text(
            'Lokasi: ${record.locationLabel}',
            style: const TextStyle(color: AppPalette.textSecondary),
          ),
          Text(
            'Jarak ke titik event: ${record.distanceMeters?.toStringAsFixed(1) ?? '-'} meter',
            style: const TextStyle(color: AppPalette.textSecondary),
          ),
          if (record.hasNote) ...[
            const SizedBox(height: 8),
            Text(
              'Catatan: ${record.note}',
              style: const TextStyle(color: AppPalette.textSecondary),
            ),
          ],
          if (record.hasEvidencePhoto && onPreviewPhoto != null) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onPreviewPhoto,
              icon: const Icon(Icons.image_outlined),
              label: const Text('Lihat foto bukti'),
            ),
          ],
        ],
      ),
    );
  }
}
