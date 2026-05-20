import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:identimate_test1/core/services/location_service.dart';
import 'package:identimate_test1/features/events/data/event_repository.dart';
import 'package:identimate_test1/features/events/domain/campus_event.dart';
import 'package:identimate_test1/shared/models/app_user_session.dart';
import 'package:identimate_test1/shared/widgets/app_page_scaffold.dart';

class EventEditorScreen extends StatefulWidget {
  const EventEditorScreen({
    super.key,
    required this.session,
    this.initialEvent,
  });

  final AppUserSession session;
  final CampusEvent? initialEvent;

  @override
  State<EventEditorScreen> createState() => _EventEditorScreenState();
}

class _EventEditorScreenState extends State<EventEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _radiusController = TextEditingController(text: '200');
  final _repository = EventRepository();
  final _locationService = LocationService();

  DateTime? _startAt;
  DateTime? _endAt;
  double? _latitude;
  double? _longitude;
  bool _isSaving = false;

  bool get _isEditing => widget.initialEvent != null;

  @override
  void initState() {
    super.initState();
    final initialEvent = widget.initialEvent;
    if (initialEvent != null) {
      _titleController.text = initialEvent.title;
      _descriptionController.text = initialEvent.description;
      _radiusController.text = initialEvent.radiusMeters.toStringAsFixed(0);
      _startAt = initialEvent.startAt;
      _endAt = initialEvent.endAt;
      _latitude = initialEvent.latitude;
      _longitude = initialEvent.longitude;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _radiusController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final now = DateTime.now();
    final initial = isStart ? (_startAt ?? now) : (_endAt ?? _startAt ?? now);

    final date = await showDatePicker(
      context: context,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 730)),
      initialDate: initial,
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;

    final selected = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    setState(() {
      if (isStart) {
        _startAt = selected;
        if (_endAt != null && _endAt!.isBefore(selected)) {
          _endAt = selected.add(const Duration(hours: 1));
        }
      } else {
        _endAt = selected;
      }
    });
  }

  Future<void> _pickCurrentLocation() async {
    final snapshot = await _locationService.getCurrentLocation();
    if (!mounted) return;

    final position = snapshot.position;
    if (position == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(snapshot.message)),
      );
      return;
    }

    setState(() {
      _latitude = position.latitude;
      _longitude = position.longitude;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_startAt == null || _endAt == null || _latitude == null || _longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lengkapi waktu event dan lokasi terlebih dahulu.')),
      );
      return;
    }
    if (_endAt!.isBefore(_startAt!) || _endAt!.isAtSameMomentAs(_startAt!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Waktu selesai harus setelah waktu mulai.')),
      );
      return;
    }

    final radius = double.tryParse(_radiusController.text.trim());
    if (radius == null || radius <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Radius validasi harus lebih dari 0 meter.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      await _repository.saveEvent(
        actor: widget.session,
        title: _titleController.text,
        description: _descriptionController.text,
        startAt: _startAt!,
        endAt: _endAt!,
        latitude: _latitude!,
        longitude: _longitude!,
        radiusMeters: radius,
        existingEvent: widget.initialEvent,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Event berhasil diperbarui.' : 'Event berhasil dibuat.'),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan event: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  String _formatDateTime(DateTime? value) {
    if (value == null) return '-';
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(value.day)}/${two(value.month)}/${value.year} ${two(value.hour)}:${two(value.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return AppPageScaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Event' : 'Buat Event'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppHeroBanner(
            title: _isEditing ? 'Perbarui Event Kampus' : 'Buat Event Kampus',
            subtitle:
                'Tentukan waktu, radius, dan titik lokasi agar modul absensi di fase berikutnya punya fondasi yang akurat.',
            icon: _isEditing ? Icons.edit_calendar_outlined : Icons.event_available_outlined,
          ),
          const SizedBox(height: 18),
          AppPanel(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AppSectionTitle(
                    title: 'Informasi Event',
                    subtitle: 'Data ini akan dipakai di daftar event, detail event, dan proses absensi.',
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Nama event',
                      prefixIcon: Icon(Icons.event_note_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Nama event wajib diisi';
                      }
                      if (value.trim().length < 4) {
                        return 'Nama event minimal 4 karakter';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi event',
                      alignLabelWithHint: true,
                      prefixIcon: Icon(Icons.notes_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Deskripsi event wajib diisi';
                      }
                      if (value.trim().length < 10) {
                        return 'Deskripsi event minimal 10 karakter';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _radiusController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      LengthLimitingTextInputFormatter(5),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Radius validasi (meter)',
                      prefixIcon: Icon(Icons.radio_button_checked_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _pickDateTime(isStart: true),
                        icon: const Icon(Icons.schedule_outlined),
                        label: Text('Mulai: ${_formatDateTime(_startAt)}'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _pickDateTime(isStart: false),
                        icon: const Icon(Icons.event_outlined),
                        label: Text('Selesai: ${_formatDateTime(_endAt)}'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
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
                          'Titik lokasi event',
                          style: TextStyle(
                            color: AppPalette.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _latitude == null || _longitude == null
                              ? 'Belum ada lokasi yang dipilih'
                              : '${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)}',
                          style: const TextStyle(color: AppPalette.textSecondary),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _pickCurrentLocation,
                          icon: const Icon(Icons.my_location_outlined),
                          label: const Text('Gunakan lokasi saat ini'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: _isSaving ? null : _save,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_isSaving ? 'Menyimpan...' : 'Simpan event'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
