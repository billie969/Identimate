import 'package:geolocator/geolocator.dart';

enum LocationAccessState {
  ready,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  error,
}

class LocationSnapshot {
  const LocationSnapshot({
    required this.state,
    this.position,
    required this.message,
  });

  final LocationAccessState state;
  final Position? position;
  final String message;

  bool get hasPosition => position != null;
}

class LocationService {
  Future<LocationSnapshot> getCurrentLocation({
    bool requestPermission = true,
  }) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationSnapshot(
          state: LocationAccessState.serviceDisabled,
          message: 'Layanan lokasi belum aktif.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && requestPermission) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return const LocationSnapshot(
          state: LocationAccessState.permissionDenied,
          message: 'Izin lokasi belum diberikan.',
        );
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationSnapshot(
          state: LocationAccessState.permissionDeniedForever,
          message: 'Izin lokasi ditolak permanen. Buka pengaturan aplikasi.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      return LocationSnapshot(
        state: LocationAccessState.ready,
        position: position,
        message: 'Lokasi berhasil didapatkan.',
      );
    } catch (error) {
      return LocationSnapshot(
        state: LocationAccessState.error,
        message: 'Gagal mengambil lokasi: $error',
      );
    }
  }

  double distanceBetween({
    required double startLatitude,
    required double startLongitude,
    required double endLatitude,
    required double endLongitude,
  }) {
    return Geolocator.distanceBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    );
  }

  String formatCoordinates(Position position) {
    return formatCoordinatesFromValues(
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }

  String formatCoordinatesFromValues({
    required double latitude,
    required double longitude,
  }) {
    return '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
  }
}
