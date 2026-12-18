import 'dart:math';
import 'package:geolocator/geolocator.dart';

enum GpsReadStatus {
  ready,
  serviceDisabled,
  permissionDenied,
  unavailable,
}

class DeviceGpsResult {
  final double? lat;
  final double? lng;
  final GpsReadStatus status;

  const DeviceGpsResult({
    this.lat,
    this.lng,
    required this.status,
  });

  bool get hasCoordinates => lat != null && lng != null;
}

class LocationService {
  static double haversineMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const r = 6371000.0;
    final dLat = (lat2 - lat1) * pi / 180.0;
    final dLng = (lng2 - lng1) * pi / 180.0;
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180.0) *
            cos(lat2 * pi / 180.0) *
            sin(dLng / 2) *
            sin(dLng / 2);
    return 2 * r * atan2(sqrt(a), sqrt(1 - a));
  }

  Future<DeviceGpsResult> readDeviceGps() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        return const DeviceGpsResult(status: GpsReadStatus.serviceDisabled);
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const DeviceGpsResult(status: GpsReadStatus.permissionDenied);
      }

      try {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 7),
          ),
        );
        return DeviceGpsResult(
          lat: pos.latitude,
          lng: pos.longitude,
          status: GpsReadStatus.ready,
        );
      } catch (_) {
        final lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null) {
          return DeviceGpsResult(
            lat: lastKnown.latitude,
            lng: lastKnown.longitude,
            status: GpsReadStatus.ready,
          );
        }
        return const DeviceGpsResult(status: GpsReadStatus.unavailable);
      }
    } catch (_) {
      return const DeviceGpsResult(status: GpsReadStatus.unavailable);
    }
  }

  Future<({double lat, double lng})?> tryReadDeviceGps() async {
    final res = await readDeviceGps();
    if (res.lat != null && res.lng != null) {
      return (lat: res.lat!, lng: res.lng!);
    }
    return null;
  }
}
