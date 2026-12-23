import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';

/// قراءة موحدة قادمة من مستشعرات Android عبر القناة الأصلية.
class QiblaSensorReading {
  const QiblaSensorReading({
    required this.available,
    required this.heading,
    required this.magneticField,
    required this.accuracy,
    required this.sensor,
    this.pitch,
    this.roll,
  });

  /// هل يوجد مستشعر اتجاه صالح على الجهاز؟
  final bool available;

  /// الاتجاه من الشمال الحقيقي بالدرجات في المدى [0, 360)، أو null عند غياب القراءة.
  final double? heading;

  /// شدة المجال المغناطيسي بوحدة µT، أو null عند غياب القراءة.
  final double? magneticField;

  /// دقة المستشعر وفق ثوابت Android:
  /// 0 = غير موثوق، 1 = منخفضة، 2 = متوسطة، 3 = عالية.
  final int accuracy;

  /// نوع المستشعر المستخدم: rotation_vector أو geomagnetic_rotation_vector
  /// أو accelerometer_magnetometer أو unavailable.
  final String sensor;

  /// زاوية ميل الهاتف للأعلى/الأسفل بالدرجات من مصفوفة الدوران، أو null.
  final double? pitch;

  /// زاوية ميل الهاتف يمينًا/يسارًا بالدرجات من مصفوفة الدوران، أو null.
  final double? roll;

  /// القراءة موثوقة بما يكفي لبدء/الاستمرار في احتساب الاصطفاف.
  bool get isReliable =>
      available &&
      heading != null &&
      pitch != null &&
      roll != null &&
      accuracy >= QiblaSensorReading.mediumAccuracy;

  static const int unreliableAccuracy = 0;
  static const int lowAccuracy = 1;
  static const int mediumAccuracy = 2;
  static const int highAccuracy = 3;

  static const QiblaSensorReading unavailable = QiblaSensorReading(
    available: false,
    heading: null,
    magneticField: null,
    accuracy: unreliableAccuracy,
    sensor: 'unavailable',
  );
}

/// غلاف Dart للقناة الأصلية الخاصة بمستشعرات القبلة وصوت التنبيه.
class QiblaSensorService {
  static const EventChannel _sensorEvents =
      EventChannel('rafiq_al_darb/qibla_sensors');
  static const MethodChannel _native =
      MethodChannel('rafiq_al_darb/native');

  Stream<QiblaSensorReading>? _readings;

  /// تيار قراءات المستشعر. يُفتح الاشتراك الأصلي عند أول مستمع ويُغلق عند إلغائه.
  Stream<QiblaSensorReading> get readings {
    return _readings ??=
        _sensorEvents.receiveBroadcastStream().map(_parseReading);
  }

  QiblaSensorReading _parseReading(dynamic event) {
    if (event is! Map) {
      return QiblaSensorReading.unavailable;
    }
    final Map<Object?, Object?> map = Map<Object?, Object?>.from(event);
    final bool available = map['available'] == true;
    final double? heading = _toDouble(map['heading']);
    final double? magneticField = _toDouble(map['magneticField']);
    final int accuracy = _toInt(map['accuracy']);
    final String sensor = map['sensor']?.toString() ?? 'unavailable';
    final double? pitch = _toDouble(map['pitch']);
    final double? roll = _toDouble(map['roll']);
    return QiblaSensorReading(
      available: available,
      heading: heading,
      magneticField: magneticField,
      accuracy: accuracy,
      sensor: sensor,
      pitch: pitch,
      roll: roll,
    );
  }

  double? _toDouble(Object? value) {
    if (value is num && value.isFinite) {
      return value.toDouble();
    }
    return null;
  }

  int _toInt(Object? value) {
    if (value is num) {
      return value.toInt();
    }
    return 0;
  }

  /// إرسال إحداثيات الموقع إلى الجهة الأصلية لحساب الانحراف المغناطيسي.
  Future<void> setLocation(double latitude, double longitude) async {
    try {
      await _native.invokeMethod<void>('setQiblaLocation', <String, dynamic>{
        'latitude': latitude,
        'longitude': longitude,
      });
    } on MissingPluginException {
      // منصات غير Android: تبقى القراءة غير متاحة دون تعطيل الشاشة.
    } on PlatformException {
      // نتجاهل فشل تحديث الموقع؛ ستظل القراءة غير مصححة حتى المحاولة التالية.
    }
  }

  /// تشغيل نبضتي التنبيه القصيرتين عند الانتقال إلى حالة الاصطفاف.
  Future<void> playAlignmentBeep() async {
    try {
      await _native.invokeMethod<bool>('playQiblaBeep');
    } on MissingPluginException {
      // لا يوجد تنفيذ أصلي على هذه المنصة.
    } on PlatformException {
      // فشل الصوت لا يجب أن يعطل حالة الاصطفاف.
    }
  }

  /// إلغاء أي نبضة معلقة وتحرير موارد ToneGenerator.
  Future<void> stopAlignmentBeep() async {
    try {
      await _native.invokeMethod<void>('stopQiblaBeep');
    } on MissingPluginException {
      // لا يوجد تنفيذ أصلي على هذه المنصة.
    } on PlatformException {
      // تجاهل أخطاء الإيقاف.
    }
  }
}

/// مرشح دائري للزوايا: ينعم الفرق الزاوي الأقصر بدل المتوسط الخطي
/// حتى لا يحدث قفز عند عبور 0°/360°.
class CircularAngleFilter {
  CircularAngleFilter({
    this.timeConstant = const Duration(milliseconds: 120),
  });

  final Duration timeConstant;
  final Stopwatch _clock = Stopwatch();
  double? _value;
  int? _lastSampleMicros;

  double? get value => _value;

  double add(double angle) {
    final double normalized = normalize360(angle);
    final int nowMicros;
    if (!_clock.isRunning) {
      _clock.start();
      nowMicros = _clock.elapsedMicroseconds;
    } else {
      nowMicros = _clock.elapsedMicroseconds;
    }

    if (_value == null || _lastSampleMicros == null) {
      _value = normalized;
      _lastSampleMicros = nowMicros;
      return normalized;
    }

    final double dtSeconds =
        ((nowMicros - _lastSampleMicros!) / 1000000.0)
            .clamp(0.001, 1.0)
            .toDouble();
    _lastSampleMicros = nowMicros;
    final double tau = math.max(timeConstant.inMicroseconds / 1000000.0, 0.001);
    final double alpha = 1.0 - math.exp(-dtSeconds / tau);
    final double difference = shortestSignedAngle(normalized - _value!);
    _value = normalize360(_value! + difference * alpha);
    return _value!;
  }

  void reset() {
    _value = null;
    _lastSampleMicros = null;
    _clock.stop();
    _clock.reset();
  }
}

/// تطبيع الزاوية إلى المدى [0, 360).
double normalize360(double angle) {
  final double value = angle % 360.0;
  return value < 0 ? value + 360.0 : value;
}

/// أقصر فرق زاوي موقّع في المدى (-180, 180].
double shortestSignedAngle(double angle) {
  double value = angle % 360.0;
  if (value > 180.0) {
    value -= 360.0;
  } else if (value <= -180.0) {
    value += 360.0;
  }
  return value;
}
