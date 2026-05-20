import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:identimate_test1/core/session_role.dart';
import 'package:identimate_test1/photo_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'camera_screen.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final _eventController = TextEditingController();
  final _radiusController = TextEditingController(text: '200');
  final _reasonController = TextEditingController();

  bool _isAdmin = false;
  bool _isLoading = true;
  DateTime? _startTime;
  DateTime? _endTime;
  String _adminEventLocation = 'Belum ditentukan';
  double? _adminLat;
  double? _adminLng;

  List<Map<String, dynamic>> _events = [];
  List<Map<String, dynamic>> _records = [];
  final Map<String, _AttendanceDraft> _drafts = {};

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final admin = await SessionRole.isAdmin();
    if (!mounted) return;
    setState(() => _isAdmin = admin);
    await _loadEvents();
    await _loadRecords();
    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  Future<void> _loadEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList('attendance_events') ?? [];
    final parsed = <Map<String, dynamic>>[];

    for (final raw in rawList) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          parsed.add(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {
        continue;
      }
    }

    parsed.sort((a, b) {
      final aStart = DateTime.tryParse(a['start']?.toString() ?? '');
      final bStart = DateTime.tryParse(b['start']?.toString() ?? '');
      if (aStart == null && bStart == null) return 0;
      if (aStart == null) return 1;
      if (bStart == null) return -1;
      return aStart.compareTo(bStart);
    });

    if (!mounted) return;
    setState(() => _events = parsed);
  }

  Future<void> _loadRecords() async {
    final prefs = await SharedPreferences.getInstance();
    final nim = prefs.getString('user_nim') ?? 'unknown';
    final rawList = prefs.getStringList('attendance_$nim') ?? [];
    final parsed = <Map<String, dynamic>>[];

    for (final raw in rawList) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          parsed.add(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {
        continue;
      }
    }

    if (!mounted) return;
    setState(() => _records = parsed);
  }

  Future<Position?> _getPosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      return Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _pickAdminLocation() async {
    final position = await _getPosition();
    if (position == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal mengambil lokasi admin')),
      );
      return;
    }

    if (!mounted) return;
    setState(() {
      _adminLat = position.latitude;
      _adminLng = position.longitude;
      _adminEventLocation =
          '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}';
    });
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final now = DateTime.now();
    final initial = isStart ? (_startTime ?? now) : (_endTime ?? _startTime ?? now);

    final date = await showDatePicker(
      context: context,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365)),
      initialDate: initial,
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;

    final result = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    setState(() {
      if (isStart) {
        _startTime = result;
      } else {
        _endTime = result;
      }
    });
  }

  Future<void> _createEvent() async {
    final eventName = _eventController.text.trim();
    final radius = double.tryParse(_radiusController.text.trim()) ?? 200;

    if (eventName.isEmpty ||
        _startTime == null ||
        _endTime == null ||
        _adminLat == null ||
        _adminLng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lengkapi nama event, waktu, dan lokasi terlebih dahulu'),
        ),
      );
      return;
    }

    if (_endTime!.isBefore(_startTime!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Waktu selesai harus setelah waktu mulai')),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final creator = prefs.getString('user_nim') ?? 'admin';
    final eventId = DateTime.now().millisecondsSinceEpoch.toString();

    final event = {
      'id': eventId,
      'name': eventName,
      'start': _startTime!.toIso8601String(),
      'end': _endTime!.toIso8601String(),
      'lat': _adminLat,
      'lng': _adminLng,
      'radius': radius,
      'creator': creator,
      'createdAt': DateTime.now().toIso8601String(),
      'features': {
        'photoProof': true,
        'locationCheck': true,
        'hadir': true,
        'izin': true,
        'sakit': true,
      },
    };

    final list = prefs.getStringList('attendance_events') ?? [];
    list.insert(0, jsonEncode(event));
    await prefs.setStringList('attendance_events', list.take(200).toList());

    if (!mounted) return;
    setState(() {
      _eventController.clear();
      _radiusController.text = '200';
      _startTime = null;
      _endTime = null;
      _adminLat = null;
      _adminLng = null;
      _adminEventLocation = 'Belum ditentukan';
    });

    await _loadEvents();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Event berhasil dibuat')),
    );
  }

  Future<void> _deleteEvent(String eventId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('attendance_events') ?? [];
    list.removeWhere((raw) {
      try {
        final decoded = jsonDecode(raw);
        return decoded is Map && decoded['id']?.toString() == eventId;
      } catch (_) {
        return false;
      }
    });
    await prefs.setStringList('attendance_events', list);
    await _loadEvents();
  }

  Future<void> _checkEventLocation(Map<String, dynamic> event) async {
    final eventId = event['id']?.toString() ?? '';
    final targetLat = (event['lat'] as num?)?.toDouble();
    final targetLng = (event['lng'] as num?)?.toDouble();
    final radius = (event['radius'] as num?)?.toDouble() ?? 200;

    if (eventId.isEmpty || targetLat == null || targetLng == null) return;

    final position = await _getPosition();
    if (position == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lokasi user tidak dapat dideteksi')),
      );
      return;
    }

    final distance = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      targetLat,
      targetLng,
    );

    final draft = _draftFor(eventId);
    draft.locationText =
        '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}';
    draft.distanceMeter = distance;
    draft.checkedAt = DateTime.now();
    draft.isInsideRadius = distance <= radius;

    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          draft.isInsideRadius
              ? 'Lokasi valid, jarak ${distance.toStringAsFixed(1)} meter dari titik event'
              : 'Lokasi terdeteksi, tetapi masih ${distance.toStringAsFixed(1)} meter dari titik event',
        ),
      ),
    );
  }

  Future<void> _captureProof(Map<String, dynamic> event) async {
    final eventId = event['id']?.toString() ?? '';
    if (eventId.isEmpty) return;

    final result = await Navigator.of(context).push<PhotoModel>(
      MaterialPageRoute(builder: (context) => const CameraScreen()),
    );
    if (result == null || !mounted) return;

    final draft = _draftFor(eventId);
    draft.proofPath = result.path;
    draft.capturedAt = DateTime.now();

    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Foto bukti berhasil disimpan sementara')),
    );
  }

  Future<String?> _askReason(String label) async {
    _reasonController.clear();

    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 18,
            bottom: MediaQuery.of(context).viewInsets.bottom + 18,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Alasan $label',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppPalette.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Tuliskan alasan singkat agar status kehadiran tersimpan lebih jelas.',
                style: TextStyle(color: AppPalette.textSecondary),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _reasonController,
                maxLines: 3,
                autofocus: true,
                style: const TextStyle(color: AppPalette.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Alasan',
                  hintText: 'Contoh: sedang sakit / ada keperluan keluarga',
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () =>
                    Navigator.of(context).pop(_reasonController.text.trim()),
                child: const Text('Simpan Alasan'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _submitAttendance(Map<String, dynamic> event, String status) async {
    final eventId = event['id']?.toString() ?? '';
    final eventName = event['name']?.toString() ?? 'Event';
    final start = DateTime.tryParse(event['start']?.toString() ?? '');
    final end = DateTime.tryParse(event['end']?.toString() ?? '');
    final targetLat = (event['lat'] as num?)?.toDouble();
    final targetLng = (event['lng'] as num?)?.toDouble();
    final radius = (event['radius'] as num?)?.toDouble() ?? 200;

    if (eventId.isEmpty || start == null || end == null) return;
    if (_isLocked(event)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Event sudah selesai dan absensi terkunci')),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final nim = prefs.getString('user_nim') ?? 'unknown';
    final name = prefs.getString('user_name') ?? 'Mahasiswa';
    final draft = _draftFor(eventId);

    String locationText = '-';
    String reason = '';
    double? distanceMeter;

    if (status == 'Hadir') {
      final position = await _getPosition();
      if (position == null || targetLat == null || targetLng == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lokasi user wajib aktif untuk status hadir')),
        );
        return;
      }

      distanceMeter = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        targetLat,
        targetLng,
      );
      locationText =
          '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}';

      draft.locationText = locationText;
      draft.distanceMeter = distanceMeter;
      draft.checkedAt = DateTime.now();
      draft.isInsideRadius = distanceMeter <= radius;

      if (distanceMeter > radius) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Status hadir ditolak karena jarak ${distanceMeter.toStringAsFixed(1)} meter melebihi radius ${radius.toStringAsFixed(0)} meter',
            ),
          ),
        );
        return;
      }

      if (draft.proofPath == null || draft.proofPath!.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto bukti wajib untuk status hadir')),
        );
        return;
      }
    } else {
      final inputReason = await _askReason(status);
      if (inputReason == null || inputReason.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Alasan $status wajib diisi')),
        );
        return;
      }
      reason = inputReason;

      final position = await _getPosition();
      if (position != null) {
        locationText =
            '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}';
      }
    }

    final record = {
      'eventId': eventId,
      'event': eventName,
      'status': status,
      'nim': nim,
      'name': name,
      'time': DateTime.now().toIso8601String(),
      'location': locationText,
      'distanceMeter': distanceMeter?.toStringAsFixed(1) ?? '-',
      'proofPath': draft.proofPath ?? '',
      'reason': reason,
      'eventWindow': '${_formatDateTime(start)} - ${_formatDateTime(end)}',
    };

    final list = prefs.getStringList('attendance_$nim') ?? [];
    list.insert(0, jsonEncode(record));
    await prefs.setStringList('attendance_$nim', list.take(300).toList());

    await _loadRecords();
    if (!mounted) return;
    setState(() {
      if (status == 'Hadir') {
        _drafts.remove(eventId);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Status $status untuk "$eventName" berhasil disimpan')),
    );
  }

  _AttendanceDraft _draftFor(String eventId) {
    return _drafts.putIfAbsent(eventId, _AttendanceDraft.new);
  }

  bool _isLocked(Map<String, dynamic> event) {
    final end = DateTime.tryParse(event['end']?.toString() ?? '');
    if (end == null) return false;
    return DateTime.now().isAfter(end);
  }

  String _eventStateLabel(Map<String, dynamic> event) {
    final start = DateTime.tryParse(event['start']?.toString() ?? '');
    final end = DateTime.tryParse(event['end']?.toString() ?? '');
    if (start == null || end == null) return 'Tidak valid';
    final now = DateTime.now();
    if (now.isBefore(start)) return 'Akan Datang';
    if (now.isAfter(end)) return 'Terkunci';
    return 'Sedang Berlangsung';
  }

  Color _eventStateColor(Map<String, dynamic> event) {
    final label = _eventStateLabel(event);
    if (label == 'Sedang Berlangsung') return AppPalette.success;
    if (label == 'Terkunci') return AppPalette.warning;
    return AppPalette.textSecondary;
  }

  String _formatDateTime(DateTime? value) {
    if (value == null) return '-';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(value.day)}/${two(value.month)}/${value.year} ${two(value.hour)}:${two(value.minute)}';
  }

  String _formatRawDateTime(String raw) {
    return _formatDateTime(DateTime.tryParse(raw));
  }

  @override
  void dispose() {
    _eventController.dispose();
    _radiusController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isAdmin ? 'Absen Kegiatan Admin' : 'Absen Kegiatan'),
      ),
      body: AppBackground(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                physics: const BouncingScrollPhysics(),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  AppHeroBanner(
                    title: _isAdmin ? 'Kelola Event Kegiatan' : 'Absensi Kegiatan',
                    subtitle: _isAdmin
                        ? 'Atur event, lokasi pelaksanaan, dan rentang waktu. Setelah waktu selesai, event otomatis terkunci.'
                        : 'Cek lokasi, siapkan foto bukti, lalu kirim status hadir, izin, atau sakit sesuai kondisi.',
                    icon: _isAdmin
                        ? Icons.event_available_outlined
                        : Icons.fact_check_outlined,
                    actions: [
                      AppMetricChip(
                        icon: Icons.event_note_outlined,
                        label: 'Total event',
                        value: '${_events.length}',
                      ),
                      AppMetricChip(
                        icon: Icons.history_toggle_off_outlined,
                        label: 'Riwayat',
                        value: '${_records.length}',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_isAdmin) ...[
                    _buildAdminComposer(),
                    const SizedBox(height: 16),
                  ],
                  const AppSectionTitle(
                    title: 'Daftar Event',
                    subtitle: 'Gunakan tombol fitur di dalam kartu event untuk memproses absensi.',
                  ),
                  const SizedBox(height: 12),
                  if (_events.isEmpty)
                    AppPanel(
                      child: Column(
                        children: [
                          const Icon(
                            Icons.event_busy_outlined,
                            size: 54,
                            color: AppPalette.textSecondary,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Belum ada event',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppPalette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _isAdmin
                                ? 'Buat event baru agar mahasiswa bisa mulai melakukan absensi.'
                                : 'Tunggu admin membuat event kegiatan terlebih dahulu.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppPalette.textSecondary),
                          ),
                        ],
                      ),
                    )
                  else
                    ..._events.map(_buildEventCard),
                  const SizedBox(height: 18),
                  const AppSectionTitle(
                    title: 'Riwayat Absen',
                    subtitle: 'Data kehadiran tersimpan per pengguna dan bisa dilihat kembali.',
                  ),
                  const SizedBox(height: 12),
                  if (_records.isEmpty)
                    AppPanel(
                      child: Column(
                        children: [
                          const Icon(
                            Icons.assignment_late_outlined,
                            size: 52,
                            color: AppPalette.textSecondary,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Belum ada riwayat absen',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppPalette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Riwayat akan muncul setelah kamu mengirim status ke event yang tersedia.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppPalette.textSecondary),
                          ),
                        ],
                      ),
                    )
                  else
                    ..._records.map(_buildRecordCard),
                ],
              ),
      ),
    );
  }

  Widget _buildAdminComposer() {
    return AppPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSectionTitle(
            title: 'Buat Event Baru',
            subtitle: 'Tentukan lokasi dan jam pelaksanaan agar absensi bisa tervalidasi otomatis.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _eventController,
            style: const TextStyle(color: AppPalette.textPrimary),
            decoration: const InputDecoration(
              labelText: 'Nama Event/Kegiatan',
              prefixIcon: Icon(Icons.event_note_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _radiusController,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            style: const TextStyle(color: AppPalette.textPrimary),
            decoration: const InputDecoration(
              labelText: 'Radius validasi (meter)',
              prefixIcon: Icon(Icons.radio_button_checked_outlined),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: () => _pickDateTime(isStart: true),
                icon: const Icon(Icons.schedule_outlined),
                label: Text('Mulai: ${_formatDateTime(_startTime)}'),
              ),
              OutlinedButton.icon(
                onPressed: () => _pickDateTime(isStart: false),
                icon: const Icon(Icons.event_outlined),
                label: Text('Selesai: ${_formatDateTime(_endTime)}'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _pickAdminLocation,
            icon: const Icon(Icons.place_outlined),
            label: Text('Set Lokasi Event: $_adminEventLocation'),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              _FeatureBadge(icon: Icons.photo_camera_outlined, label: 'Foto bukti'),
              _FeatureBadge(icon: Icons.my_location_outlined, label: 'Lokasi'),
              _FeatureBadge(icon: Icons.how_to_reg_outlined, label: 'Hadir'),
              _FeatureBadge(icon: Icons.healing_outlined, label: 'Izin / Sakit'),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _createEvent,
            icon: const Icon(Icons.add_task),
            label: const Text('Simpan Event'),
          ),
        ],
      ),
    );
  }

  Widget _buildEventCard(Map<String, dynamic> event) {
    final eventId = event['id']?.toString() ?? '';
    final start = _formatRawDateTime(event['start']?.toString() ?? '');
    final end = _formatRawDateTime(event['end']?.toString() ?? '');
    final lat = (event['lat'] as num?)?.toDouble();
    final lng = (event['lng'] as num?)?.toDouble();
    final radius = (event['radius'] as num?)?.toDouble() ?? 200;
    final draft = _draftFor(eventId);
    final locked = _isLocked(event);

    return AppPanel(
      margin: const EdgeInsets.only(bottom: 12),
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
                      event['name']?.toString() ?? '-',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Jadwal: $start - $end',
                      style: const TextStyle(color: AppPalette.textSecondary),
                    ),
                    Text(
                      'Lokasi: ${lat?.toStringAsFixed(5) ?? '-'}, ${lng?.toStringAsFixed(5) ?? '-'}',
                      style: const TextStyle(color: AppPalette.textSecondary),
                    ),
                    Text(
                      'Radius valid: ${radius.toStringAsFixed(0)} meter',
                      style: const TextStyle(color: AppPalette.textSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _eventStateColor(event).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _eventStateColor(event).withValues(alpha: 0.45)),
                ),
                child: Text(
                  _eventStateLabel(event),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _eventStateColor(event),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              _FeatureBadge(icon: Icons.photo_camera_outlined, label: 'Foto bukti'),
              _FeatureBadge(icon: Icons.pin_drop_outlined, label: 'Lokasi live'),
              _FeatureBadge(icon: Icons.toggle_on_outlined, label: 'Hadir / Izin / Sakit'),
            ],
          ),
          const SizedBox(height: 14),
          if (_isAdmin)
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: () => _deleteEvent(eventId),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Hapus Event'),
              ),
            )
          else ...[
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
                    'Panel Fitur',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppPalette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Lokasi terakhir: ${draft.locationText ?? 'Belum dicek'}',
                    style: const TextStyle(color: AppPalette.textSecondary),
                  ),
                  Text(
                    'Jarak: ${draft.distanceMeter == null ? '-' : '${draft.distanceMeter!.toStringAsFixed(1)} meter'}',
                    style: const TextStyle(color: AppPalette.textSecondary),
                  ),
                  Text(
                    'Foto bukti: ${draft.proofPath == null ? 'Belum ada' : 'Siap dikirim'}',
                    style: const TextStyle(color: AppPalette.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      OutlinedButton.icon(
                        onPressed: locked ? null : () => _checkEventLocation(event),
                        icon: const Icon(Icons.my_location_outlined),
                        label: const Text('Cek Lokasi'),
                      ),
                      OutlinedButton.icon(
                        onPressed: locked ? null : () => _captureProof(event),
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: const Text('Foto Bukti'),
                      ),
                    ],
                  ),
                  if (draft.proofPath != null) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.file(
                        File(draft.proofPath!),
                        height: 160,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            height: 120,
                            alignment: Alignment.center,
                            color: AppPalette.surfaceSoft,
                            child: const Text('Foto bukti tidak dapat ditampilkan'),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: locked ? null : () => _submitAttendance(event, 'Hadir'),
                  icon: const Icon(Icons.how_to_reg_outlined),
                  label: const Text('Hadir'),
                ),
                OutlinedButton.icon(
                  onPressed: locked ? null : () => _submitAttendance(event, 'Izin'),
                  icon: const Icon(Icons.assignment_late_outlined),
                  label: const Text('Izin'),
                ),
                OutlinedButton.icon(
                  onPressed: locked ? null : () => _submitAttendance(event, 'Sakit'),
                  icon: const Icon(Icons.healing_outlined),
                  label: const Text('Sakit'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRecordCard(Map<String, dynamic> record) {
    final proofPath = record['proofPath']?.toString() ?? '';
    final status = record['status']?.toString() ?? '-';
    final Color badgeColor = status == 'Hadir'
        ? AppPalette.success
        : status == 'Sakit'
            ? AppPalette.warning
            : AppPalette.textSecondary;

    return AppPanel(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  record['event']?.toString() ?? '-',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppPalette.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Waktu kirim: ${_formatRawDateTime(record['time']?.toString() ?? '')}',
            style: const TextStyle(color: AppPalette.textSecondary),
          ),
          Text(
            'Jadwal event: ${record['eventWindow'] ?? '-'}',
            style: const TextStyle(color: AppPalette.textSecondary),
          ),
          Text(
            'Lokasi: ${record['location'] ?? '-'}',
            style: const TextStyle(color: AppPalette.textSecondary),
          ),
          Text(
            'Jarak ke titik event: ${record['distanceMeter'] ?? '-'} meter',
            style: const TextStyle(color: AppPalette.textSecondary),
          ),
          if ((record['reason']?.toString() ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Alasan: ${record['reason']}',
              style: const TextStyle(color: AppPalette.textSecondary),
            ),
          ],
          if (proofPath.isNotEmpty) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                showDialog<void>(
                  context: context,
                  builder: (context) {
                    return Dialog(
                      child: Image.file(
                        File(proofPath),
                        errorBuilder: (context, error, stackTrace) {
                          return const Padding(
                            padding: EdgeInsets.all(24),
                            child: Text('Foto bukti tidak dapat ditampilkan'),
                          );
                        },
                      ),
                    );
                  },
                );
              },
              icon: const Icon(Icons.image_outlined),
              label: const Text('Lihat Foto Bukti'),
            ),
          ],
        ],
      ),
    );
  }
}

class _AttendanceDraft {
  String? proofPath;
  String? locationText;
  double? distanceMeter;
  DateTime? capturedAt;
  DateTime? checkedAt;
  bool isInsideRadius = false;
}

class _FeatureBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeatureBadge({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppPalette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppPalette.accent),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: AppPalette.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
