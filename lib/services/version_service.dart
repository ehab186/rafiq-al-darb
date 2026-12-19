import 'package:flutter/services.dart';

/// قراءة رقم الإصدار من إعدادات البناء الفعلية للتطبيق على أندرويد.
class VersionService {
  const VersionService();

  static const MethodChannel _channel = MethodChannel('rafiq_al_darb/native');

  Future<String?> appVersion() async {
    try {
      final String? version = await _channel.invokeMethod<String>(
        'appVersion',
      );
      if (version == null || version.trim().isEmpty) {
        return null;
      }
      return version.trim();
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
