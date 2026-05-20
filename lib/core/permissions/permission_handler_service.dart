// lib/core/permissions/permission_handler_service.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// ═══════════════════════════════════════════════════════════════════
/// PermissionHandlerService
///
/// Service terpusat untuk semua permission request dalam aplikasi.
/// Menangani 3 state permission:
///   1. [undetermined] → Belum pernah diminta (tampilkan rationale dulu)
///   2. [denied]       → Ditolak, bisa diminta lagi
///   3. [permanentlyDenied] → Ditolak permanen, arahkan ke Settings
/// ═══════════════════════════════════════════════════════════════════
class PermissionHandlerService {
  // Singleton pattern
  static final PermissionHandlerService _instance =
      PermissionHandlerService._internal();
  factory PermissionHandlerService() => _instance;
  PermissionHandlerService._internal();

  // ─────────────────────────────────────────────────────────────────
  // 📷 CAMERA PERMISSION
  // ─────────────────────────────────────────────────────────────────

  /// Request permission kamera dengan rationale dialog terlebih dahulu.
  ///
  /// Flow:
  /// 1. Cek status permission saat ini
  /// 2. Jika belum diminta → tampilkan rationale → request permission
  /// 3. Jika ditolak → tampilkan dialog penjelasan → request lagi
  /// 4. Jika ditolak permanen → arahkan ke Settings
  Future<PermissionResult> requestCameraPermission(
      BuildContext context) async {
    final status = await Permission.camera.status;

    // Belum pernah diminta atau bisa diminta lagi
    if (status.isGranted) {
      return PermissionResult.granted;
    }

    if (status.isDenied || status.isRestricted) {
      // Tampilkan rationale sebelum meminta permission
      final shouldRequest = await _showRationaleDialog(
        context: context,
        icon: Icons.camera_alt_rounded,
        iconColor: const Color(0xFF6C63FF),
        title: 'Izin Kamera Diperlukan',
        description:
            'IdentiMate perlu mengakses kamera Anda untuk:\n\n'
            '• Mengambil foto profil\n'
            '• Memfoto dokumen verifikasi identitas\n\n'
            'Foto hanya akan digunakan untuk keperluan akun Anda '
            'dan tidak dibagikan kepada pihak ketiga.',
        primaryButtonText: 'Izinkan Kamera',
        secondaryButtonText: 'Nanti Saja',
      );

      if (!shouldRequest) return PermissionResult.cancelled;

      final result = await Permission.camera.request();
      return _mapPermissionStatus(result);
    }

    if (status.isPermanentlyDenied) {
      await _showPermanentlyDeniedDialog(
        context: context,
        permissionName: 'Kamera',
        instruction:
            'Buka Pengaturan → Aplikasi → IdentiMate → Izin → Aktifkan Kamera',
      );
      return PermissionResult.permanentlyDenied;
    }

    return PermissionResult.denied;
  }

  // ─────────────────────────────────────────────────────────────────
  // 🖼️ GALLERY / STORAGE PERMISSION
  // ─────────────────────────────────────────────────────────────────

  /// Request permission galeri/penyimpanan.
  /// Di Android 13+ menggunakan READ_MEDIA_IMAGES, di bawahnya READ_EXTERNAL_STORAGE.
  Future<PermissionResult> requestGalleryPermission(
      BuildContext context) async {
    // Android 13+ menggunakan permission berbeda
    final Permission permission = _getStoragePermission();
    final status = await permission.status;

    if (status.isGranted || status.isLimited) {
      return PermissionResult.granted;
    }

    if (status.isDenied || status.isRestricted) {
      final shouldRequest = await _showRationaleDialog(
        context: context,
        icon: Icons.photo_library_rounded,
        iconColor: const Color(0xFF43B97F),
        title: 'Izin Galeri Diperlukan',
        description:
            'IdentiMate perlu mengakses galeri Anda untuk:\n\n'
            '• Memilih foto profil dari perangkat\n'
            '• Memilih dokumen atau gambar untuk verifikasi\n\n'
            'Kami hanya akan mengakses file yang Anda pilih secara langsung.',
        primaryButtonText: 'Izinkan Galeri',
        secondaryButtonText: 'Nanti Saja',
      );

      if (!shouldRequest) return PermissionResult.cancelled;

      final result = await permission.request();
      return _mapPermissionStatus(result);
    }

    if (status.isPermanentlyDenied) {
      await _showPermanentlyDeniedDialog(
        context: context,
        permissionName: 'Galeri/Penyimpanan',
        instruction:
            'Buka Pengaturan → Aplikasi → IdentiMate → Izin → Aktifkan Penyimpanan/Foto',
      );
      return PermissionResult.permanentlyDenied;
    }

    return PermissionResult.denied;
  }

  /// Request kamera DAN galeri secara bersamaan (untuk image picker).
  Future<PermissionResult> requestCameraAndGalleryPermission(
      BuildContext context) async {
    final Permission storagePermission = _getStoragePermission();

    final statuses = await [
      Permission.camera,
      storagePermission,
    ].request();

    final cameraStatus = statuses[Permission.camera]!;
    final storageStatus = statuses[storagePermission]!;

    if (cameraStatus.isPermanentlyDenied || storageStatus.isPermanentlyDenied) {
      await _showPermanentlyDeniedDialog(
        context: context,
        permissionName: 'Kamera dan Galeri',
        instruction:
            'Buka Pengaturan → Aplikasi → IdentiMate → Izin → Aktifkan Kamera dan Penyimpanan',
      );
      return PermissionResult.permanentlyDenied;
    }

    if (cameraStatus.isGranted && storageStatus.isGranted) {
      return PermissionResult.granted;
    }

    return PermissionResult.denied;
  }

  // ─────────────────────────────────────────────────────────────────
  // 📍 LOCATION PERMISSION (Foreground)
  // ─────────────────────────────────────────────────────────────────

  /// Request permission lokasi foreground (saat app aktif).
  /// Ini yang direkomendasikan untuk live tracking yang aman di Play Store.
  Future<PermissionResult> requestLocationPermission(
      BuildContext context) async {
    final status = await Permission.locationWhenInUse.status;

    if (status.isGranted) {
      return PermissionResult.granted;
    }

    if (status.isDenied || status.isRestricted) {
      final shouldRequest = await _showRationaleDialog(
        context: context,
        icon: Icons.location_on_rounded,
        iconColor: const Color(0xFFFF6B6B),
        title: 'Izin Lokasi Diperlukan',
        description:
            'IdentiMate memerlukan akses lokasi Anda untuk:\n\n'
            '• Menampilkan posisi real-time ke admin tim\n'
            '• Memverifikasi kehadiran Anda di area kerja\n'
            '• Keamanan dan transparansi sesi kerja Anda\n\n'
            '📌 Lokasi hanya dibagikan saat Anda aktif menggunakan '
            'aplikasi dan berhenti otomatis saat Anda menutupnya.',
        primaryButtonText: 'Izinkan Lokasi',
        secondaryButtonText: 'Tolak',
      );

      if (!shouldRequest) return PermissionResult.cancelled;

      final result = await Permission.locationWhenInUse.request();
      return _mapPermissionStatus(result);
    }

    if (status.isPermanentlyDenied) {
      await _showPermanentlyDeniedDialog(
        context: context,
        permissionName: 'Lokasi',
        instruction:
            'Buka Pengaturan → Aplikasi → IdentiMate → Izin → Pilih "Hanya Saat Menggunakan App"',
      );
      return PermissionResult.permanentlyDenied;
    }

    return PermissionResult.denied;
  }

  /// Request permission lokasi background.
  /// ⚠️ GUNAKAN HANYA JIKA BENAR-BENAR DIPERLUKAN
  /// Akan memicu review manual Google dan Apple.
  Future<PermissionResult> requestBackgroundLocationPermission(
      BuildContext context) async {
    // Pastikan foreground location sudah diizinkan terlebih dahulu
    final foregroundResult = await requestLocationPermission(context);
    if (foregroundResult != PermissionResult.granted) {
      return foregroundResult;
    }

    final bgStatus = await Permission.locationAlways.status;

    if (bgStatus.isGranted) {
      return PermissionResult.granted;
    }

    // Tampilkan penjelasan khusus untuk background location
    final shouldRequest = await _showRationaleDialog(
      context: context,
      icon: Icons.location_searching_rounded,
      iconColor: const Color(0xFFFF9F43),
      title: 'Akses Lokasi di Latar Belakang',
      description:
          'Untuk memastikan kehadiran Anda terpantau selama jam kerja, '
          'IdentiMate perlu mengakses lokasi bahkan saat aplikasi tidak aktif.\n\n'
          '⚠️ Anda akan diarahkan ke Pengaturan untuk mengaktifkan '
          '"Izinkan Setiap Saat" pada izin lokasi.\n\n'
          '📌 Data lokasi hanya digunakan selama jam kerja yang Anda tentukan.',
      primaryButtonText: 'Buka Pengaturan',
      secondaryButtonText: 'Tidak Sekarang',
    );

    if (!shouldRequest) return PermissionResult.cancelled;

    // Android 11+: harus buka Settings secara manual
    if (Platform.isAndroid) {
      final result = await Permission.locationAlways.request();
      if (result.isPermanentlyDenied || result.isDenied) {
        await openAppSettings();
      }
      return _mapPermissionStatus(result);
    }

    // iOS: bisa request langsung
    final result = await Permission.locationAlways.request();
    return _mapPermissionStatus(result);
  }

  // ─────────────────────────────────────────────────────────────────
  // 🔔 NOTIFICATION PERMISSION (untuk status tracking)
  // ─────────────────────────────────────────────────────────────────

  Future<PermissionResult> requestNotificationPermission(
      BuildContext context) async {
    final status = await Permission.notification.status;

    if (status.isGranted) return PermissionResult.granted;

    if (status.isDenied) {
      final shouldRequest = await _showRationaleDialog(
        context: context,
        icon: Icons.notifications_active_rounded,
        iconColor: const Color(0xFF6C63FF),
        title: 'Aktifkan Notifikasi',
        description:
            'Izinkan IdentiMate mengirim notifikasi untuk:\n\n'
            '• Status persetujuan absensi\n'
            '• Pengingat jam masuk dan keluar\n'
            '• Update dari admin tim Anda\n\n'
            'Anda bisa mengatur jenis notifikasi kapan saja di Pengaturan.',
        primaryButtonText: 'Aktifkan',
        secondaryButtonText: 'Lewati',
      );

      if (!shouldRequest) return PermissionResult.cancelled;
      final result = await Permission.notification.request();
      return _mapPermissionStatus(result);
    }

    if (status.isPermanentlyDenied) {
      await _showPermanentlyDeniedDialog(
        context: context,
        permissionName: 'Notifikasi',
        instruction:
            'Buka Pengaturan → Aplikasi → IdentiMate → Notifikasi → Aktifkan',
      );
      return PermissionResult.permanentlyDenied;
    }

    return PermissionResult.denied;
  }

  // ─────────────────────────────────────────────────────────────────
  // 🔧 PRIVATE HELPER METHODS
  // ─────────────────────────────────────────────────────────────────

  /// Menentukan permission storage yang tepat berdasarkan versi Android.
  Permission _getStoragePermission() {
    if (Platform.isAndroid) {
      // Android 13+ (API 33) menggunakan permission granular
      return Permission.photos;
    }
    return Permission.storage;
  }

  /// Mapping dari PermissionStatus ke PermissionResult custom.
  PermissionResult _mapPermissionStatus(PermissionStatus status) {
    if (status.isGranted || status.isLimited) return PermissionResult.granted;
    if (status.isPermanentlyDenied) return PermissionResult.permanentlyDenied;
    return PermissionResult.denied;
  }

  /// Dialog rationale - ditampilkan SEBELUM meminta permission.
  /// Best practice: jelaskan manfaat agar user tidak langsung menolak.
  Future<bool> _showRationaleDialog({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
    required String primaryButtonText,
    required String secondaryButtonText,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _PermissionRationaleDialog(
        icon: icon,
        iconColor: iconColor,
        title: title,
        description: description,
        primaryButtonText: primaryButtonText,
        secondaryButtonText: secondaryButtonText,
      ),
    );
    return result ?? false;
  }

  /// Dialog saat permission ditolak permanen → arahkan ke Settings.
  Future<void> _showPermanentlyDeniedDialog({
    required BuildContext context,
    required String permissionName,
    required String instruction,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _PermanentlyDeniedDialog(
        permissionName: permissionName,
        instruction: instruction,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// RESULT ENUM
// ═══════════════════════════════════════════════════════════════════

enum PermissionResult {
  granted,
  denied,
  permanentlyDenied,
  cancelled,
}

// ═══════════════════════════════════════════════════════════════════
// RATIONALE DIALOG WIDGET
// ═══════════════════════════════════════════════════════════════════

class _PermissionRationaleDialog extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String description;
  final String primaryButtonText;
  final String secondaryButtonText;

  const _PermissionRationaleDialog({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.description,
    required this.primaryButtonText,
    required this.secondaryButtonText,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon container
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 36, color: iconColor),
            ),
            const SizedBox(height: 20),

            // Title
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),

            // Description
            Text(
              description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.7),
                height: 1.5,
              ),
              textAlign: TextAlign.left,
            ),
            const SizedBox(height: 24),

            // Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(secondaryButtonText),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: iconColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: Text(primaryButtonText),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// PERMANENTLY DENIED DIALOG WIDGET
// ═══════════════════════════════════════════════════════════════════

class _PermanentlyDeniedDialog extends StatelessWidget {
  final String permissionName;
  final String instruction;

  const _PermanentlyDeniedDialog({
    required this.permissionName,
    required this.instruction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Warning icon
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.settings_suggest_rounded,
                size: 36,
                color: Colors.orange,
              ),
            ),
            const SizedBox(height: 20),

            Text(
              'Izin $permissionName Diblokir',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),

            Text(
              'Anda telah memblokir izin $permissionName. '
              'Untuk mengaktifkannya kembali:\n\n$instruction',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.7),
                height: 1.5,
              ),
              textAlign: TextAlign.left,
            ),
            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(context);
                      await openAppSettings();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: const Text('Buka Pengaturan'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
