import 'dart:io';

import 'package:flutter/material.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:identimate_test1/features/attendance/data/attendance_repository.dart';
import 'package:identimate_test1/features/attendance/domain/attendance_record.dart';
import 'package:identimate_test1/features/attendance/domain/attendance_status.dart';
import 'package:identimate_test1/shared/models/app_user_session.dart';
import 'package:identimate_test1/shared/widgets/empty_state_view.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({
    super.key,
    required this.session,
  });

  final AppUserSession session;

  @override
  State<AttendanceHistoryScreen> createState() => _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  final _attendanceRepository = AttendanceRepository();

  List<AttendanceRecord> _records = [];
  AttendanceStatus? _filter;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final records = await _attendanceRepository.getAttendanceHistory(
        widget.session.npm,
      );
      if (!mounted) return;
      setState(() {
        _records = records;
        _errorMessage = null;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = '$error';
        _isLoading = false;
      });
    }
  }

  List<AttendanceRecord> get _filteredRecords {
    if (_filter == null) return _records;
    return _records.where((record) => record.status == _filter).toList();
  }

  int _countByStatus(AttendanceStatus status) {
    return _records.where((record) => record.status == status).length;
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
    final filteredRecords = _filteredRecords;

    return RefreshIndicator(
      onRefresh: _loadHistory,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        children: [
          Text(
            'History',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppPalette.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Riwayat absensi tersimpan per akun aktif. Data ini menunjukkan bukti kehadiran, alasan, dan hasil validasi event.',
            style: const TextStyle(
              color: AppPalette.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _SummaryCard(
                  title: 'Total absensi',
                  value: '${_records.length}',
                  icon: Icons.history_outlined,
                  emphasize: true,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SummaryCard(
                  title: 'Hadir',
                  value: '${_countByStatus(AttendanceStatus.hadir)}',
                  icon: Icons.how_to_reg_outlined,
                  color: AppPalette.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _SummaryCard(
                  title: 'Izin',
                  value: '${_countByStatus(AttendanceStatus.izin)}',
                  icon: Icons.assignment_late_outlined,
                  color: AppPalette.textSecondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SummaryCard(
                  title: 'Sakit',
                  value: '${_countByStatus(AttendanceStatus.sakit)}',
                  icon: Icons.healing_outlined,
                  color: AppPalette.warning,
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
                label: AttendanceStatus.hadir.label,
                selected: _filter == AttendanceStatus.hadir,
                onTap: () => setState(() => _filter = AttendanceStatus.hadir),
              ),
              _FilterChip(
                label: AttendanceStatus.izin.label,
                selected: _filter == AttendanceStatus.izin,
                onTap: () => setState(() => _filter = AttendanceStatus.izin),
              ),
              _FilterChip(
                label: AttendanceStatus.sakit.label,
                selected: _filter == AttendanceStatus.sakit,
                onTap: () => setState(() => _filter = AttendanceStatus.sakit),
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
          else if (_errorMessage != null)
            AppPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AppSectionTitle(
                    title: 'Riwayat Gagal Dimuat',
                    subtitle:
                        'Coba muat ulang agar data attendance dari akun aktif bisa terbaca lagi.',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage!,
                    style: const TextStyle(color: AppPalette.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _loadHistory,
                    icon: const Icon(Icons.refresh_outlined),
                    label: const Text('Coba lagi'),
                  ),
                ],
              ),
            )
          else if (filteredRecords.isEmpty)
            AppPanel(
              child: EmptyStateView(
                icon: Icons.history_toggle_off_outlined,
                title: _records.isEmpty
                    ? 'Belum ada riwayat absensi'
                    : 'Tidak ada data untuk filter ini',
                subtitle: _records.isEmpty
                    ? 'Riwayat akan muncul setelah kamu mengirim absensi pada event yang tersedia.'
                    : 'Ubah filter atau lakukan refresh untuk melihat riwayat lainnya.',
              ),
            )
          else
            Column(
              children: [
                for (final record in filteredRecords)
                  _HistoryCard(
                    record: record,
                    statusColor: _statusColor(record.status),
                    submittedAt: _formatDateTime(record.submittedAt),
                    eventWindow: _formatEventWindow(record.eventWindow),
                    onPreviewPhoto: record.hasEvidencePhoto
                        ? () {
                            _showPhotoPreview(record.evidencePhotoPath);
                          }
                        : null,
                  ),
              ],
            ),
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
    this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final bool emphasize;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? AppPalette.accent;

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
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: accent),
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? AppPalette.accent.withValues(alpha: 0.14)
              : Colors.white.withValues(alpha: 0.04),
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

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.record,
    required this.statusColor,
    required this.submittedAt,
    required this.eventWindow,
    this.onPreviewPhoto,
  });

  final AttendanceRecord record;
  final Color statusColor;
  final String submittedAt;
  final String eventWindow;
  final VoidCallback? onPreviewPhoto;

  @override
  Widget build(BuildContext context) {
    return AppPanel(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  record.eventName,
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
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  record.status.label,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Waktu kirim: $submittedAt',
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
            const SizedBox(height: 12),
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
