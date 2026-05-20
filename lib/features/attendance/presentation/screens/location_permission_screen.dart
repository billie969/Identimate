import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:identimate_test1/core/services/location_service.dart';
import 'package:identimate_test1/shared/widgets/app_page_scaffold.dart';

class LocationPermissionScreen extends StatefulWidget {
  const LocationPermissionScreen({super.key});

  @override
  State<LocationPermissionScreen> createState() =>
      _LocationPermissionScreenState();
}

class _LocationPermissionScreenState extends State<LocationPermissionScreen> {
  final _locationService = LocationService();

  LocationSnapshot? _snapshot;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    final snapshot = await _locationService.getCurrentLocation(
      requestPermission: false,
    );
    if (!mounted) return;
    setState(() {
      _snapshot = snapshot;
      _isLoading = false;
    });
  }

  Future<void> _requestPermission() async {
    setState(() => _isLoading = true);
    final snapshot = await _locationService.getCurrentLocation(
      requestPermission: true,
    );
    if (!mounted) return;

    setState(() {
      _snapshot = snapshot;
      _isLoading = false;
    });

    if (snapshot.state == LocationAccessState.ready) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _openLocationSettings() async {
    await Geolocator.openLocationSettings();
    if (!mounted) return;
    await _loadStatus();
  }

  Future<void> _openAppSettings() async {
    await Geolocator.openAppSettings();
    if (!mounted) return;
    await _loadStatus();
  }

  IconData _iconFor(LocationAccessState state) {
    switch (state) {
      case LocationAccessState.ready:
        return Icons.location_on_outlined;
      case LocationAccessState.serviceDisabled:
        return Icons.location_disabled_outlined;
      case LocationAccessState.permissionDenied:
      case LocationAccessState.permissionDeniedForever:
        return Icons.lock_outlined;
      case LocationAccessState.error:
        return Icons.error_outline;
    }
  }

  String _titleFor(LocationAccessState state) {
    switch (state) {
      case LocationAccessState.ready:
        return 'Izin lokasi sudah siap';
      case LocationAccessState.serviceDisabled:
        return 'Aktifkan layanan lokasi';
      case LocationAccessState.permissionDenied:
        return 'Berikan izin lokasi';
      case LocationAccessState.permissionDeniedForever:
        return 'Izin lokasi diblokir';
      case LocationAccessState.error:
        return 'Lokasi belum tersedia';
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    final state = snapshot?.state ?? LocationAccessState.error;

    return AppPageScaffold(
      appBar: AppBar(title: const Text('Izin Lokasi')),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppHeroBanner(
            title: 'Validasi Lokasi Event',
            subtitle:
                'Absensi hadir memakai lokasi live agar kehadiran tidak bisa dikirim dari luar radius event.',
            icon: Icons.my_location_outlined,
          ),
          const SizedBox(height: 18),
          AppPanel(
            child: _isLoading
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        _iconFor(state),
                        size: 52,
                        color: AppPalette.accent,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _titleFor(state),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppPalette.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        snapshot?.message ??
                            'Status lokasi akan muncul setelah pengecekan selesai.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppPalette.textSecondary,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: _requestPermission,
                        icon: const Icon(Icons.gps_fixed_outlined),
                        label: const Text('Coba ambil izin lagi'),
                      ),
                      const SizedBox(height: 10),
                      if (state == LocationAccessState.serviceDisabled)
                        OutlinedButton.icon(
                          onPressed: _openLocationSettings,
                          icon: const Icon(Icons.settings_outlined),
                          label: const Text('Buka pengaturan lokasi'),
                        ),
                      if (state == LocationAccessState.permissionDeniedForever)
                        OutlinedButton.icon(
                          onPressed: _openAppSettings,
                          icon: const Icon(Icons.app_settings_alt_outlined),
                          label: const Text('Buka pengaturan aplikasi'),
                        ),
                      if (state == LocationAccessState.ready)
                        OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).pop(true),
                          icon: const Icon(Icons.check_circle_outline),
                          label: const Text('Kembali ke absensi'),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
