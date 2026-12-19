import 'package:flutter/services.dart';

/// يطلب قائمة المشاركة الأصلية من Android دون إضافة حزمة خارجية.
class AdhkarShareService {
  const AdhkarShareService();

  static const MethodChannel _channel = MethodChannel('rafiq_al_darb/native');

  Future<bool> shareText(String text) async {
    try {
      final bool? result = await _channel.invokeMethod<bool>(
        'shareText',
        <String, Object>{'text': text},
      );
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
