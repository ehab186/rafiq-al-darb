import 'dart:async';

import 'package:flutter/widgets.dart' show Locale;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

enum LocationStatus {
  success,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  failed,
}

/// نتيجة محاولة تحديد الموقع.
class LocationResult {
  const LocationResult({
    required this.status,
    this.latitude,
    this.longitude,
    this.city,
    this.country,
  });

  final LocationStatus status;
  final double? latitude;
  final double? longitude;
  final String? city;
  final String? country;

  bool get hasCoordinates => latitude != null && longitude != null;

  bool get nameResolved => city != null && city!.trim().isNotEmpty;
}

/// خدمة الموقع: تتحقق من الخدمة والإذن، تفتح إعدادات النظام عند الحاجة،
/// ثم تجلب إحداثيات حديثة وتحاول معرفة المدينة والدولة.
class LocationService {
  const LocationService();

  Future<LocationResult> determineLocation() async {
    try {
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        await Geolocator.openLocationSettings();
        return const LocationResult(status: LocationStatus.serviceDisabled);
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        await Geolocator.openAppSettings();
        return const LocationResult(
          status: LocationStatus.permissionDeniedForever,
        );
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        return const LocationResult(status: LocationStatus.permissionDenied);
      }

      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 25),
        ),
      );

      String? city;
      String? country;
      try {
        final Geocoding geocoding = Geocoding(locale: const Locale('ar'));
        if (await geocoding.isPresent()) {
          final List<Placemark> placemarks = await geocoding
              .placemarkFromCoordinates(
                position.latitude,
                position.longitude,
              );
          if (placemarks.isNotEmpty) {
            final Placemark placemark = placemarks.first;
            city = _firstNonEmpty(<String?>[
              placemark.locality,
              placemark.subAdministrativeArea,
              placemark.administrativeArea,
            ]);
            country = _firstNonEmpty(<String?>[placemark.country]);
          }
        }
      } catch (_) {
        // نحتفظ بالإحداثيات الصحيحة، ويمكن للمستخدم إدخال اسم المدينة يدويًا.
      }

      return LocationResult(
        status: LocationStatus.success,
        latitude: position.latitude,
        longitude: position.longitude,
        city: city,
        country: country,
      );
    } on TimeoutException {
      return const LocationResult(status: LocationStatus.failed);
    } on LocationServiceDisabledException {
      await Geolocator.openLocationSettings();
      return const LocationResult(status: LocationStatus.serviceDisabled);
    } on PermissionDeniedException {
      return const LocationResult(status: LocationStatus.permissionDenied);
    } catch (_) {
      return const LocationResult(status: LocationStatus.failed);
    }
  }

  static String? _firstNonEmpty(List<String?> values) {
    for (final String? value in values) {
      if (value != null && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return null;
  }
}
