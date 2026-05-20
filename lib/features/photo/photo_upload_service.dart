// lib/features/photo/photo_upload_service.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/permissions/permission_handler_service.dart';

/// ═══════════════════════════════════════════════════════════════════
/// 📷 CONTOH IMPLEMENTASI: FITUR UPLOAD FOTO
///
/// Mendemonstrasikan penggunaan permission_handler untuk:
/// - Mengambil foto dari kamera
/// - Memilih foto dari galeri
/// - Menampilkan bottom sheet pilihan sumber foto
/// ═══════════════════════════════════════════════════════════════════
class PhotoUploadService {
  final _permissionService = PermissionHandlerService();
  final _imagePicker = ImagePicker();

  /// Tampilkan bottom sheet untuk memilih sumber foto.
  Future<File?> pickPhoto(BuildContext context) async {
    final source = await _showImageSourceBottomSheet(context);
    if (source == null) return null;

    return source == ImageSource.camera
        ? await _pickFromCamera(context)
        : await _pickFromGallery(context);
  }

  /// Ambil foto dari kamera.
  Future<File?> _pickFromCamera(BuildContext context) async {
    // Request permission kamera dengan rationale dialog
    final result = await _permissionService.requestCameraPermission(context);

    switch (result) {
      case PermissionResult.granted:
        try {
          final XFile? image = await _imagePicker.pickImage(
            source: ImageSource.camera,
            maxWidth: 1920,
            maxHeight: 1080,
            imageQuality: 85, // Kompres untuk efisiensi upload
          );
          if (image != null) return File(image.path);
        } catch (e) {
          _showErrorSnackBar(context, 'Gagal membuka kamera: $e');
        }
        return null;

      case PermissionResult.denied:
        _showErrorSnackBar(
          context,
          'Izin kamera diperlukan untuk mengambil foto.',
        );
        return null;

      case PermissionResult.permanentlyDenied:
        // Dialog sudah ditampilkan di service, tidak perlu snackbar
        return null;

      case PermissionResult.cancelled:
        return null;
    }
  }

  /// Pilih foto dari galeri.
  Future<File?> _pickFromGallery(BuildContext context) async {
    // Request permission galeri
    final result = await _permissionService.requestGalleryPermission(context);

    switch (result) {
      case PermissionResult.granted:
        try {
          final XFile? image = await _imagePicker.pickImage(
            source: ImageSource.gallery,
            maxWidth: 1920,
            maxHeight: 1080,
            imageQuality: 85,
          );
          if (image != null) return File(image.path);
        } catch (e) {
          _showErrorSnackBar(context, 'Gagal membuka galeri: $e');
        }
        return null;

      case PermissionResult.denied:
        _showErrorSnackBar(
          context,
          'Izin galeri diperlukan untuk memilih foto.',
        );
        return null;

      case PermissionResult.permanentlyDenied:
        return null;

      case PermissionResult.cancelled:
        return null;
    }
  }

  /// Bottom sheet modern untuk memilih sumber foto.
  Future<ImageSource?> _showImageSourceBottomSheet(
      BuildContext context) async {
    return showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            Text(
              'Pilih Sumber Foto',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),

            // Kamera option
            _SourceTile(
              icon: Icons.camera_alt_rounded,
              iconColor: const Color(0xFF6C63FF),
              title: 'Kamera',
              subtitle: 'Ambil foto baru',
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            const SizedBox(height: 8),

            // Galeri option
            _SourceTile(
              icon: Icons.photo_library_rounded,
              iconColor: const Color(0xFF43B97F),
              title: 'Galeri',
              subtitle: 'Pilih dari foto tersimpan',
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            const SizedBox(height: 8),

            // Batal
            _SourceTile(
              icon: Icons.close_rounded,
              iconColor: Colors.grey,
              title: 'Batal',
              subtitle: 'Tutup menu ini',
              onTap: () => Navigator.pop(context),
            ),

            // Safe area padding
            SizedBox(height: MediaQuery.of(context).padding.bottom),
          ],
        ),
      ),
    );
  }

  void _showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SourceTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: iconColor.withOpacity(0.15)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(subtitle,
                    style: TextStyle(
                        color: Colors.grey.shade600, fontSize: 12)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
