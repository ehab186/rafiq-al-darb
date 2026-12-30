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

class _ResolvedLocationName {
  const _ResolvedLocationName({this.city, this.country});

  final String? city;
  final String? country;
}

/// خدمة الموقع: تتحقق من الخدمة والإذن، تفتح إعدادات النظام عند الحاجة،
/// ثم تجلب إحداثيات حديثة وتحاول معرفة المدينة والدولة.
class LocationService {
  const LocationService();

  Future<LocationResult> determineLocation({
    Locale locale = const Locale('ar'),
  }) async {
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
        final _ResolvedLocationName resolved = await _resolvePlaceName(
          latitude: position.latitude,
          longitude: position.longitude,
          locale: locale,
        );
        city = resolved.city;
        country = resolved.country;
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

  /// يعيد تسمية الإحداثيات المحفوظة حسب اللغة دون طلب موقع GPS جديد.
  Future<LocationResult> resolveLocationName({
    required double latitude,
    required double longitude,
    required Locale locale,
  }) async {
    try {
      final _ResolvedLocationName resolved = await _resolvePlaceName(
        latitude: latitude,
        longitude: longitude,
        locale: locale,
      );
      return LocationResult(
        status: LocationStatus.success,
        latitude: latitude,
        longitude: longitude,
        city: resolved.city,
        country: resolved.country,
      );
    } catch (_) {
      return const LocationResult(status: LocationStatus.failed);
    }
  }

  Future<_ResolvedLocationName> _resolvePlaceName({
    required double latitude,
    required double longitude,
    required Locale locale,
  }) async {
    final Geocoding geocoding = Geocoding(locale: locale);
    if (!await geocoding.isPresent()) {
      return const _ResolvedLocationName();
    }
    final List<Placemark> placemarks = await geocoding
        .placemarkFromCoordinates(latitude, longitude);
    if (placemarks.isEmpty) {
      return const _ResolvedLocationName();
    }
    // نفحص كل النتائج لا أولها فقط، ونختار المدينة لا اسم الحي أو المنطقة:
    // في مصر تعيد الخدمة اسم المنطقة في locality (مثل «المندرة قبلي»)
    // بينما المدينة/المحافظة في administrativeArea (مثل «الإسكندرية»)،
    // وفي بقية الدول locality هي المدينة عادة. والبلد من country.
    String? country;
    for (final Placemark placemark in placemarks) {
      country ??= _firstNonEmpty(<String?>[placemark.country]);
    }
    final bool isEgypt =
        country == 'مصر' ||
        country?.toLowerCase() == 'egypt' ||
        placemarks.first.isoCountryCode == 'EG';
    String? city;
    for (final Placemark placemark in placemarks) {
      city ??= _firstNonEmpty(
        isEgypt
            ? <String?>[
                _stripGovernoratePrefix(placemark.administrativeArea),
                placemark.subAdministrativeArea,
                placemark.locality,
              ]
            : <String?>[
                placemark.locality,
                placemark.subAdministrativeArea,
                placemark.administrativeArea,
              ],
      );
      if (city != null) {
        break;
      }
    }
    return _ResolvedLocationName(city: city, country: country);
  }

  static String? _stripGovernoratePrefix(String? value) {
    if (value == null) {
      return null;
    }
    String trimmed = value.trim();
    for (final String prefix in <String>['محافظة ', 'Governorate of ']) {
      if (trimmed.startsWith(prefix)) {
        trimmed = trimmed.substring(prefix.length).trim();
      }
    }
    return trimmed.isEmpty ? null : trimmed;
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
