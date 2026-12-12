import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';

class LocationException implements Exception {
  LocationException(this.message);
  final String message;

  @override
  String toString() => message;
}

class GeoPoint {
  GeoPoint(this.latitude, this.longitude, {this.accuracy});

  final double latitude;
  final double longitude;
  final double? accuracy;
}

/// Layanan lokasi: izin, posisi terkini, jarak radius, dan pemeriksaan
/// indikasi lokasi palsu.
class LocationService {
  Future<GeoPoint> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw LocationException(
        'Layanan lokasi (GPS) tidak aktif. Aktifkan lokasi lalu coba lagi.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw LocationException(
        'Izin lokasi ditolak. Absensi membutuhkan akses lokasi.',
      );
    }
    if (permission == LocationPermission.deniedForever) {
      throw LocationException(
        'Izin lokasi diblokir permanen. Buka Pengaturan iOS → Privasi → Lokasi untuk mengizinkan.',
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );

    if (position.isMocked) {
      throw LocationException(
        'Lokasi palsu terdeteksi. Matikan aplikasi Fake GPS sebelum melakukan absensi.',
      );
    }

    return GeoPoint(
      position.latitude,
      position.longitude,
      accuracy: position.accuracy,
    );
  }

  /// Jarak dalam meter antara dua titik.
  double distanceMeters(GeoPoint a, GeoPoint b) {
    const earthRadius = 6371000.0;
    final dLat = _rad(b.latitude - a.latitude);
    final dLng = _rad(b.longitude - a.longitude);
    final lat1 = _rad(a.latitude);
    final lat2 = _rad(b.latitude);
    final h =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(dLng / 2), 2);
    return 2 * earthRadius * math.asin(math.sqrt(h));
  }

  double _rad(double degrees) => degrees * math.pi / 180.0;
}
