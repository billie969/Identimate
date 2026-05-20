// lib/features/location/live_location_service.dart

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/permissions/permission_handler_service.dart';

/// ═══════════════════════════════════════════════════════════════════
/// 📍 CONTOH IMPLEMENTASI: FITUR LIVE LOCATION
///
/// Strategi yang AMAN untuk Play Store & App Store:
/// - Gunakan foreground service (bukan background location)
/// - Tampilkan notifikasi aktif saat tracking berjalan
/// - User bisa menghentikan tracking kapan saja
/// ═══════════════════════════════════════════════════════════════════

/// Model data lokasi
class LocationData {
  final double latitude;
  final double longitude;
  final double? accuracy;
  final double? speed;
  final DateTime timestamp;

  LocationData({
    required this.latitude,
    required this.longitude,
    this.accuracy,
    this.speed,
    required this.timestamp,
  });

  Map<String, dynamic> toFirestore() => {
        'lat': latitude,
        'lng': longitude,
        'accuracy': accuracy,
        'speed': speed,
        'updatedAt': timestamp.toIso8601String(),
      };
}

class LiveLocationService {
  final _permissionService = PermissionHandlerService();

  // Stream controller untuk broadcast lokasi ke UI
  final _locationController = StreamController<LocationData>.broadcast();
  Stream<LocationData> get locationStream => _locationController.stream;

  StreamSubscription<Position>? _positionSubscription;
  bool _isTracking = false;
  bool get isTracking => _isTracking;

  /// Mulai live tracking lokasi.
  /// Callback [onLocationUpdate] akan dipanggil setiap ada update.
  Future<bool> startTracking({
    required BuildContext context,
    required Function(LocationData) onLocationUpdate,
    required String userId,
  }) async {
    // Step 1: Request permission dengan rationale dialog
    final permResult =
        await _permissionService.requestLocationPermission(context);

    if (permResult != PermissionResult.granted) {
      _showTrackingError(
        context,
        'Izin lokasi diperlukan untuk memulai tracking.',
      );
      return false;
    }

    // Step 2: Cek apakah GPS aktif
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      final opened = await _showLocationServiceDialog(context);
      if (!opened) return false;

      // Tunggu user mengaktifkan GPS
      await Future.delayed(const Duration(seconds: 2));
      if (!await Geolocator.isLocationServiceEnabled()) return false;
    }

    // Step 3: Mulai stream lokasi
    _isTracking = true;

    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10, // Update setiap pergerakan 10 meter
      timeLimit: Duration(seconds: 10),
    );

    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen(
      (Position position) {
        final locationData = LocationData(
          latitude: position.latitude,
          longitude: position.longitude,
          accuracy: position.accuracy,
          speed: position.speed,
          timestamp: DateTime.now(),
        );

        // Emit ke stream (untuk UI)
        _locationController.add(locationData);

        // Callback untuk upload ke Firestore
        onLocationUpdate(locationData);
      },
      onError: (error) {
        debugPrint('Location stream error: $error');
        _isTracking = false;
      },
      cancelOnError: false,
    );

    return true;
  }

  /// Hentikan tracking lokasi.
  Future<void> stopTracking() async {
    await _positionSubscription?.cancel();
    _positionSubscription = null;
    _isTracking = false;
  }

  /// Dapatkan lokasi saat ini (one-shot, tidak streaming).
  Future<LocationData?> getCurrentLocation(BuildContext context) async {
    final permResult =
        await _permissionService.requestLocationPermission(context);

    if (permResult != PermissionResult.granted) return null;

    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      return LocationData(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
        timestamp: DateTime.now(),
      );
    } catch (e) {
      debugPrint('Gagal mendapatkan lokasi: $e');
      return null;
    }
  }

  Future<bool> _showLocationServiceDialog(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.location_off_rounded, color: Colors.orange),
            SizedBox(width: 8),
            Text('GPS Tidak Aktif'),
          ],
        ),
        content: const Text(
          'Layanan lokasi (GPS) di perangkat Anda tidak aktif. '
          'Aktifkan GPS untuk menggunakan fitur live tracking.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context, true);
              // Android: buka location settings
              if (Platform.isAndroid) {
                await Geolocator.openLocationSettings();
              }
            },
            child: const Text('Aktifkan GPS'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _showTrackingError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.location_off_rounded,
                color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(message),
          ],
        ),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void dispose() {
    _positionSubscription?.cancel();
    _locationController.close();
  }
}

// ═══════════════════════════════════════════════════════════════════
// CONTOH PENGGUNAAN DI SCREEN
// ═══════════════════════════════════════════════════════════════════

/// Contoh widget halaman live tracking.
class LiveTrackingScreen extends StatefulWidget {
  final String userId;
  const LiveTrackingScreen({super.key, required this.userId});

  @override
  State<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends State<LiveTrackingScreen> {
  final _locationService = LiveLocationService();
  LocationData? _currentLocation;
  bool _isTracking = false;

  @override
  void dispose() {
    _locationService.stopTracking();
    _locationService.dispose();
    super.dispose();
  }

  Future<void> _toggleTracking() async {
    if (_isTracking) {
      await _locationService.stopTracking();
      setState(() => _isTracking = false);
      return;
    }

    final started = await _locationService.startTracking(
      context: context,
      userId: widget.userId,
      onLocationUpdate: (locationData) {
        setState(() => _currentLocation = locationData);

        // TODO: Upload ke Firestore real-time
        // FirebaseFirestore.instance
        //     .collection('users')
        //     .doc(widget.userId)
        //     .update(locationData.toFirestore());
      },
    );

    if (started) setState(() => _isTracking = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Live Location')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Status indicator
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isTracking
                    ? Colors.green.withOpacity(0.15)
                    : Colors.grey.withOpacity(0.1),
              ),
              child: Icon(
                _isTracking
                    ? Icons.location_on_rounded
                    : Icons.location_off_rounded,
                size: 60,
                color: _isTracking ? Colors.green : Colors.grey,
              ),
            ),
            const SizedBox(height: 24),

            Text(
              _isTracking ? 'Tracking Aktif' : 'Tracking Tidak Aktif',
              style: Theme.of(context).textTheme.titleMedium,
            ),

            if (_currentLocation != null) ...[
              const SizedBox(height: 12),
              Text(
                'Lat: ${_currentLocation!.latitude.toStringAsFixed(6)}\n'
                'Lng: ${_currentLocation!.longitude.toStringAsFixed(6)}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],

            const SizedBox(height: 32),

            ElevatedButton.icon(
              onPressed: _toggleTracking,
              icon: Icon(_isTracking ? Icons.stop : Icons.play_arrow),
              label: Text(_isTracking ? 'Hentikan Tracking' : 'Mulai Tracking'),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    _isTracking ? Colors.red : const Color(0xFF6C63FF),
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
