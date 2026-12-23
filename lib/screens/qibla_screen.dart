import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../l10n/app_strings.dart';
import '../services/qibla_sensor_service.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/location_controls.dart';

/// اتجاه القبلة بالدرجات من الشمال الحقيقي انطلاقًا من الإحداثيات المحفوظة.
double qiblaBearingDegrees({
  required double latitude,
  required double longitude,
}) {
  const double kaabaLat = 21.4225;
  const double kaabaLng = 39.8262;
  final double phi1 = latitude * math.pi / 180.0;
  final double phi2 = kaabaLat * math.pi / 180.0;
  final double deltaLng = (kaabaLng - longitude) * math.pi / 180.0;
  final double y = math.sin(deltaLng);
  final double x = math.cos(phi1) * math.tan(phi2) -
      math.sin(phi1) * math.cos(deltaLng);
  final double degrees = math.atan2(y, x) * 180.0 / math.pi;
  return (degrees + 360.0) % 360.0;
}

const double _alignmentEnterTolerance = 3.0;
const int _alignmentHoldMilliseconds = 1500;
const int _alignmentExitMilliseconds = 300;

/// أقصى فاصل زمني بين قراءتين قبل اعتبار القراءة الحالية قديمة.
const Duration _readingStaleTimeout = Duration(milliseconds: 500);

/// أقصى انحراف (pitch/roll) يُعتبر عنده الهاتف في الوضع الأفقي.
const double _horizontalTiltToleranceDegrees = 12.0;

/// مدة استمرار الميل خارج الوضع الأفقي قبل إظهار تنبيه الوضع الأفقي.
const int _tiltWarningEnterDelayMilliseconds = 700;

/// مدة استمرار الهاتف أفقيًا قبل إخفاء تنبيه الوضع الأفقي (hysteresis).
const int _tiltWarningExitDelayMilliseconds = 400;

/// شاشة القبلة: بوصلة حية من مستشعرات Android مع حساب اتجاه القبلة من الموقع.
class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen>
    with WidgetsBindingObserver {
  final QiblaSensorService _sensorService = QiblaSensorService();
  final CircularAngleFilter _headingFilter = CircularAngleFilter();
  final Stopwatch _uiClock = Stopwatch()..start();

  StreamSubscription<QiblaSensorReading>? _subscription;
  double? _lastRequestedLat;
  double? _lastRequestedLng;
  int _streamToken = 0;
  bool _appActive = true;

  double? _smoothedHeading;
  double? _magneticField;
  int _accuracy = QiblaSensorReading.unreliableAccuracy;
  bool _sensorAvailable = false;

  bool _aligned = false;
  bool _beepPlayedForAlignment = false;
  Stopwatch? _enterStopwatch;
  Stopwatch? _exitStopwatch;
  int _lastUiUpdateMicros = 0;
  int? _lastReadingMicros;
  Timer? _staleTimer;

  bool _tiltWarningVisible = false;
  bool _tiltMessageVisible = false;
  int? _tiltOffSinceMicros;
  int? _tiltFlatSinceMicros;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final AppLifecycleState? lifecycleState =
        WidgetsBinding.instance.lifecycleState;
    _appActive =
        lifecycleState == null || lifecycleState == AppLifecycleState.resumed;
    unawaited(
      SystemChrome.setPreferredOrientations(
        const <DeviceOrientation>[DeviceOrientation.portraitUp],
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AppState state = AppScope.of(context);
    final double? lat = state.latitude;
    final double? lng = state.longitude;
    if (!_isValidCoordinates(lat, lng)) {
      if (_lastRequestedLat != null ||
          _lastRequestedLng != null ||
          _subscription != null) {
        _lastRequestedLat = null;
        _lastRequestedLng = null;
        _stopSensorSession();
      }
      return;
    }

    final bool locationChanged =
        lat != _lastRequestedLat || lng != _lastRequestedLng;
    if (locationChanged) {
      _lastRequestedLat = lat;
      _lastRequestedLng = lng;
      _resetMeasurementState();
      if (_appActive) {
        unawaited(_restartSensorStream(lat!, lng!));
      } else {
        _stopSensorSession();
      }
    } else if (_appActive && _subscription == null) {
      unawaited(_restartSensorStream(lat!, lng!));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bool active = state == AppLifecycleState.resumed;
    if (active == _appActive) {
      return;
    }
    _appActive = active;
    if (!active) {
      _stopSensorSession();
      return;
    }
    final double? lat = _lastRequestedLat;
    final double? lng = _lastRequestedLng;
    if (_isValidCoordinates(lat, lng)) {
      _resetMeasurementState();
      unawaited(_restartSensorStream(lat!, lng!));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _streamToken++;
    _stopStaleTimer();
    _lastReadingMicros = null;
    _stopEnterTimer();
    _stopExitTimer();
    final StreamSubscription<QiblaSensorReading>? subscription = _subscription;
    _subscription = null;
    unawaited(subscription?.cancel());
    unawaited(_sensorService.stopAlignmentBeep());
    _uiClock.stop();
    unawaited(
      SystemChrome.setPreferredOrientations(DeviceOrientation.values),
    );
    super.dispose();
  }

  bool _isValidCoordinates(double? lat, double? lng) {
    return lat != null &&
        lng != null &&
        lat.isFinite &&
        lng.isFinite &&
        lat >= -90.0 &&
        lat <= 90.0 &&
        lng >= -180.0 &&
        lng <= 180.0;
  }

  void _resetMeasurementState() {
    _stopStaleTimer();
    _lastReadingMicros = null;
    _tiltWarningVisible = false;
    _tiltMessageVisible = false;
    _tiltOffSinceMicros = null;
    _tiltFlatSinceMicros = null;
    _headingFilter.reset();
    _smoothedHeading = null;
    _magneticField = null;
    _accuracy = QiblaSensorReading.unreliableAccuracy;
    _sensorAvailable = false;
    _cancelAlignmentState(stopBeep: true);
  }

  void _stopSensorSession() {
    _streamToken++;
    final StreamSubscription<QiblaSensorReading>? subscription = _subscription;
    _subscription = null;
    unawaited(subscription?.cancel());
    _resetMeasurementState();
    unawaited(_sensorService.stopAlignmentBeep());
  }

  Future<void> _restartSensorStream(double lat, double lng) async {
    final int token = ++_streamToken;
    final StreamSubscription<QiblaSensorReading>? oldSubscription =
        _subscription;
    _subscription = null;
    await oldSubscription?.cancel();
    if (!mounted || !_appActive || token != _streamToken) {
      return;
    }
    if (_lastRequestedLat != lat || _lastRequestedLng != lng) {
      return;
    }

    // إعادة التهيئة بعد إلغاء أي اشتراك قديم حتى لا تدخل قراءة عابرة في المرشح.
    _resetMeasurementState();
    await _sensorService.setLocation(lat, lng);
    if (!mounted || !_appActive || token != _streamToken) {
      return;
    }
    if (_lastRequestedLat != lat || _lastRequestedLng != lng) {
      return;
    }
    _listenToSensors();
    _updateUi(force: true);
  }

  void _listenToSensors() {
    final int sessionToken = _streamToken;
    late final StreamSubscription<QiblaSensorReading> subscription;
    subscription = _sensorService.readings.listen(
      (QiblaSensorReading reading) {
        if (sessionToken == _streamToken) {
          _onReading(reading);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (sessionToken == _streamToken) {
          _onSensorError(error, stackTrace);
        }
      },
      onDone: () {
        if (sessionToken == _streamToken &&
            identical(_subscription, subscription)) {
          _onSensorDone();
        }
      },
    );
    _subscription = subscription;
  }

  void _stopEnterTimer() {
    _enterStopwatch?.stop();
    _enterStopwatch = null;
  }

  void _stopExitTimer() {
    _exitStopwatch?.stop();
    _exitStopwatch = null;
  }

  void _stopStaleTimer() {
    _staleTimer?.cancel();
    _staleTimer = null;
  }

  bool _clearTiltWarningState({bool closeMessage = false}) {
    final bool changed =
        _tiltWarningVisible || (closeMessage && _tiltMessageVisible);
    _tiltWarningVisible = false;
    _tiltOffSinceMicros = null;
    _tiltFlatSinceMicros = null;
    if (closeMessage) {
      _tiltMessageVisible = false;
    }
    return changed;
  }

  bool _updateTiltWarning(QiblaSensorReading reading, int nowMicros) {
    final double? pitch = reading.pitch;
    final double? roll = reading.roll;
    if (!reading.available ||
        pitch == null ||
        roll == null ||
        !pitch.isFinite ||
        !roll.isFinite) {
      return _clearTiltWarningState(closeMessage: true);
    }
    final bool horizontal =
        pitch.abs() <= _horizontalTiltToleranceDegrees &&
        roll.abs() <= _horizontalTiltToleranceDegrees;
    if (horizontal) {
      _tiltOffSinceMicros = null;
      if (!_tiltWarningVisible) {
        _tiltFlatSinceMicros = null;
        return false;
      }
      _tiltFlatSinceMicros ??= nowMicros;
      if (nowMicros - _tiltFlatSinceMicros! >=
          _tiltWarningExitDelayMilliseconds * 1000) {
        _tiltWarningVisible = false;
        _tiltMessageVisible = false;
        _tiltFlatSinceMicros = null;
        return true;
      }
      return false;
    }
    _tiltFlatSinceMicros = null;
    if (_tiltWarningVisible) {
      return false;
    }
    _tiltOffSinceMicros ??= nowMicros;
    if (nowMicros - _tiltOffSinceMicros! >=
        _tiltWarningEnterDelayMilliseconds * 1000) {
      _tiltWarningVisible = true;
      _tiltOffSinceMicros = null;
      return true;
    }
    return false;
  }

  void _armStaleTimer() {
    _stopStaleTimer();
    final int token = _streamToken;
    _staleTimer = Timer(_readingStaleTimeout, () {
      if (token != _streamToken || !mounted) {
        return;
      }
      _staleTimer = null;
      _resetMeasurementState();
      _updateUi(force: true);
    });
  }

  bool _cancelAlignmentState({bool stopBeep = true}) {
    final bool hadState = _aligned ||
        _beepPlayedForAlignment ||
        _enterStopwatch != null ||
        _exitStopwatch != null;
    _aligned = false;
    _beepPlayedForAlignment = false;
    _stopEnterTimer();
    _stopExitTimer();
    if (stopBeep && hadState) {
      unawaited(_sensorService.stopAlignmentBeep());
    }
    return hadState;
  }

  void _onSensorError(Object error, StackTrace stackTrace) {
    if (!mounted) {
      return;
    }
    _resetMeasurementState();
    unawaited(_sensorService.stopAlignmentBeep());
    _updateUi(force: true);
  }

  void _onSensorDone() {
    if (!mounted) {
      return;
    }
    _subscription = null;
    _resetMeasurementState();
    unawaited(_sensorService.stopAlignmentBeep());
    _updateUi(force: true);
  }

  void _onReading(QiblaSensorReading reading) {
    if (!mounted) {
      return;
    }
    final double? lat = _lastRequestedLat;
    final double? lng = _lastRequestedLng;
    if (!_isValidCoordinates(lat, lng)) {
      _lastRequestedLat = null;
      _lastRequestedLng = null;
      _stopSensorSession();
      _updateUi(force: true);
      return;
    }

    final int nowMicros = _uiClock.elapsedMicroseconds;
    final int? lastReadingMicros = _lastReadingMicros;
    final bool hadStaleGap = lastReadingMicros != null &&
        nowMicros - lastReadingMicros > _readingStaleTimeout.inMicroseconds;
    if (hadStaleGap) {
      // فترة الصمت لا تُحتسب ضمن مدة الثبات؛ نبدأ من قراءة حديثة تمامًا.
      _resetMeasurementState();
    }
    _lastReadingMicros = nowMicros;
    _armStaleTimer();

    bool stateChanged = hadStaleGap;
    if (reading.available != _sensorAvailable) {
      _sensorAvailable = reading.available;
      stateChanged = true;
    }
    _accuracy = reading.accuracy;
    if (reading.magneticField != _magneticField) {
      _magneticField = reading.magneticField;
    }

    final double bearing = qiblaBearingDegrees(latitude: lat!, longitude: lng!);
    final bool hasHeading = reading.available && reading.heading != null;

    if (!hasHeading) {
      final bool hadHeading = _smoothedHeading != null;
      _headingFilter.reset();
      _smoothedHeading = null;
      if (_cancelAlignmentState(stopBeep: true) || hadHeading) {
        stateChanged = true;
      }
      if (_clearTiltWarningState(closeMessage: true)) {
        stateChanged = true;
      }
      _updateUi(force: stateChanged);
      return;
    }

    // مصدر قراءة واحد للرسم وحساب الاصطفاف: القراءة المصفّاة دائريًا.
    final double smoothedHeading = _headingFilter.add(reading.heading!);
    _smoothedHeading = smoothedHeading;

    final bool reliable = reading.accuracy >= QiblaSensorReading.mediumAccuracy;
    if (!reliable) {
      // دقة منخفضة: لا يبدأ/يستمر احتساب الاصطفاف، وتُلغى الحالة الخضراء فورًا.
      if (_cancelAlignmentState(stopBeep: true)) {
        stateChanged = true;
      }
      if (_clearTiltWarningState(closeMessage: true)) {
        stateChanged = true;
      }
      _updateUi(force: stateChanged);
      return;
    }

    if (_updateTiltWarning(reading, nowMicros)) {
      stateChanged = true;
    }

    // قرص البوصلة يدور بزاوية -heading، وعلامة الكعبة مثبتة على القرص عند
    // زاوية القبلة الحقيقية، لذا يظهر موضعها على الشاشة بزاوية:
    //   markerScreenAngle = normalize360(bearing - heading)
    // المؤشر الأخضر ثابت في أعلى واجهة الهاتف (زاوية 0) نحو النقطة المرجعية.
    final double markerScreenAngle =
        normalize360(bearing - smoothedHeading);
    const double pointerScreenAngle = 0.0;
    final double angularDifference = shortestSignedAngle(
      pointerScreenAngle - markerScreenAngle,
    );
    final double absDifference = angularDifference.abs();

    if (!_aligned) {
      if (absDifference <= _alignmentEnterTolerance) {
        _enterStopwatch ??= Stopwatch()..start();
        if (_enterStopwatch!.elapsedMilliseconds >=
            _alignmentHoldMilliseconds) {
          _aligned = true;
          _stopEnterTimer();
          _stopExitTimer();
          stateChanged = true;
          if (!_beepPlayedForAlignment) {
            _beepPlayedForAlignment = true;
            unawaited(_sensorService.playAlignmentBeep());
          }
        }
      } else {
        // الإخلال قبل اكتمال 1500 مللي ثانية يعيد احتساب المدة من الصفر.
        _stopEnterTimer();
      }
    } else {
      if (absDifference > _alignmentEnterTolerance) {
        _exitStopwatch ??= Stopwatch()..start();
        if (_exitStopwatch!.elapsedMilliseconds >= _alignmentExitMilliseconds) {
          _aligned = false;
          _beepPlayedForAlignment = false;
          _stopExitTimer();
          _stopEnterTimer();
          stateChanged = true;
          unawaited(_sensorService.stopAlignmentBeep());
        }
      } else {
        _stopExitTimer();
      }
    }

    _updateUi(force: stateChanged);
  }

  void _updateUi({bool force = false}) {
    if (!mounted) {
      return;
    }
    final int nowMicros = _uiClock.elapsedMicroseconds;
    if (!force && nowMicros - _lastUiUpdateMicros < 30000) {
      return;
    }
    _lastUiUpdateMicros = nowMicros;
    setState(() {});
  }

  void _onTiltWarningPressed() {
    if (!_tiltWarningVisible || _tiltMessageVisible) {
      return;
    }
    setState(() {
      _tiltMessageVisible = true;
    });
  }

  void _onTiltMessageDismissed() {
    if (!_tiltMessageVisible) {
      return;
    }
    setState(() {
      _tiltMessageVisible = false;
    });
  }

  Future<void> _onCalibratePressed() async {
    // إعادة تهيئة المرشح، تصفير مؤقتات الاصطفاف، وإلغاء الحالة الحالية.
    _resetMeasurementState();
    if (mounted) {
      setState(() {});
    }

    final double? lat = _lastRequestedLat;
    final double? lng = _lastRequestedLng;
    if (!_isValidCoordinates(lat, lng) || !_appActive) {
      return;
    }

    // إعادة الاشتراك تفحص توفر الحساس ودقته من جديد وتستأنف القياس.
    await _restartSensorStream(lat!, lng!);
  }

  AppBar _buildAppBar(
    BuildContext context,
    AppStrings strings,
    bool dark,
  ) {
    final Color textColor =
        dark ? AppColors.cream : const Color(0xFF463116);
    return AppBar(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 0,
      leading: IconButton(
        icon: Icon(
          strings.isArabic
              ? Icons.chevron_right_rounded
              : Icons.chevron_left_rounded,
          color: textColor,
          size: 34,
        ),
        onPressed: () => Navigator.of(context).maybePop(),
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      ),
      title: Text(
        strings.qiblaTitle,
        style: TextStyle(
          color: textColor,
          fontSize: 26,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color background =
        dark ? AppColors.deepGreen : AppColors.qiblaLightBackground;
    final Color textColor = dark ? AppColors.cream : const Color(0xFF463116);
    final double? lat = state.latitude;
    final double? lng = state.longitude;

    if (!_isValidCoordinates(lat, lng)) {
      return Scaffold(
        backgroundColor: background,
        appBar: _buildAppBar(context, strings, dark),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.explore_rounded,
                  size: 54,
                  color: dark ? AppColors.gold : AppColors.emerald,
                ),
                const SizedBox(height: 14),
                Text(
                  strings.qiblaNeedLocation,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 15,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: state.locationBusy
                      ? null
                      : () => runLocationRefresh(context),
                  icon: const Icon(Icons.my_location_rounded, size: 18),
                  label: Text(strings.setLocation),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final double bearing = qiblaBearingDegrees(
      latitude: lat!,
      longitude: lng!,
    );
    final double displayHeading = _smoothedHeading ?? 0.0;
    final bool reliable = _sensorAvailable &&
        _smoothedHeading != null &&
        _accuracy >= QiblaSensorReading.mediumAccuracy;
    final bool showAligned = _aligned && reliable;

    return Scaffold(
      backgroundColor: background,
      appBar: _buildAppBar(context, strings, dark),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double compassSize =
                math.min(constraints.maxWidth, 420.0);
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(0, 8, 0, 24),
              child: Column(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: Text(
                        showAligned
                            ? strings.qiblaAligned
                            : strings.qiblaAlignInstruction,
                        key: ValueKey<bool>(showAligned),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: compassSize,
                    height: compassSize,
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: _QiblaCompassPainter(
                                heading: displayHeading,
                                qiblaBearing: bearing,
                                aligned: showAligned,
                                dark: dark,
                              ),
                            ),
                          ),
                        ),
                        if (_tiltMessageVisible)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 34),
                            child: _QiblaTiltMessage(
                              dark: dark,
                              onDismiss: _onTiltMessageDismissed,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  _QiblaBottomRow(
                    strings: strings,
                    dark: dark,
                    textColor: textColor,
                    magneticField: _magneticField,
                    bearing: bearing,
                    heading: _smoothedHeading,
                    showTiltWarning: _tiltWarningVisible,
                    onTiltWarningTap: _onTiltWarningPressed,
                    onCalibrate: _onCalibratePressed,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

String _formatQiblaAngle(double bearing, {required bool arabic}) {
  final String fixed = normalize360(bearing).toStringAsFixed(2);
  if (!arabic) {
    return '$fixed°';
  }
  const List<String> digits = <String>[
    '٠',
    '١',
    '٢',
    '٣',
    '٤',
    '٥',
    '٦',
    '٧',
    '٨',
    '٩',
  ];
  final StringBuffer buffer = StringBuffer();
  for (final int rune in fixed.runes) {
    final String character = String.fromCharCode(rune);
    if (character == '.') {
      buffer.write('٫');
    } else {
      final int? digit = int.tryParse(character);
      if (digit != null) {
        buffer.write(digits[digit]);
      } else {
        buffer.write(character);
      }
    }
  }
  buffer.write('°');
  return buffer.toString();
}

class _QiblaBottomRow extends StatelessWidget {
  const _QiblaBottomRow({
    required this.strings,
    required this.dark,
    required this.textColor,
    required this.magneticField,
    required this.bearing,
    required this.heading,
    required this.showTiltWarning,
    required this.onTiltWarningTap,
    required this.onCalibrate,
  });

  final AppStrings strings;
  final bool dark;
  final Color textColor;
  final double? magneticField;
  final double bearing;
  final double? heading;
  final bool showTiltWarning;
  final VoidCallback onTiltWarningTap;
  final VoidCallback onCalibrate;

  static const double _controlSize = 62.0;

  @override
  Widget build(BuildContext context) {
    final Color gold = dark ? AppColors.gold : const Color(0xFFC7A655);
    final String magneticText = magneticField == null
        ? '-- µT'
        : '${magneticField!.round()} µT';
    final String angleText =
        _formatQiblaAngle(bearing, arabic: strings.isArabic);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        // الترتيب البصري ثابت: الحلقة يسارًا، الزاوية وسطًا، زر المعايرة يمينًا.
        textDirection: TextDirection.ltr,
        children: <Widget>[
          Container(
            width: _controlSize,
            height: _controlSize,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: gold, width: 1.6),
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  magneticText,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    angleText,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    strings.qiblaFromNorth,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Semantics(
            button: true,
            label: strings.qiblaCalibrate,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onCalibrate,
              child: SizedBox(
                width: _controlSize,
                height: _controlSize,
                child: Stack(
                  children: <Widget>[
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _QiblaCalibrationButtonPainter(
                          gold: gold,
                          indicatorColor:
                              dark ? AppColors.cream : const Color(0xFF175E56),
                          heading: heading,
                        ),
                      ),
                    ),
                    if (showTiltWarning)
                      Positioned(
                        right: 0,
                        top: 0,
                        width: 20,
                        height: 20,
                        child: _QiblaTiltWarningBadge(
                          onTap: onTiltWarningTap,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// علامة تحذير الوضع الأفقي: الشكل المرئي 20×20 داخل زر المعايرة،
/// ومساحة اللمس الفعلية 48×48 متمركزة حول مركزه في طبقة Overlay مستقلة،
/// حتى تعمل حتى لو امتدت خارج حدود زر المعايرة والـ Stack المحيط به دون قصّ.
class _QiblaTiltWarningBadge extends StatefulWidget {
  const _QiblaTiltWarningBadge({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_QiblaTiltWarningBadge> createState() =>
      _QiblaTiltWarningBadgeState();
}

class _QiblaTiltWarningBadgeState extends State<_QiblaTiltWarningBadge> {
  final LayerLink _link = LayerLink();
  final OverlayPortalController _overlayController = OverlayPortalController();

  @override
  void initState() {
    super.initState();
    _overlayController.show();
  }

  @override
  Widget build(BuildContext context) {
    return OverlayPortal(
      controller: _overlayController,
      overlayChildBuilder: (BuildContext context) {
        return CompositedTransformFollower(
          link: _link,
          showWhenUnlinked: false,
          // الشكل المرئي 20×20 ومساحة اللمس 48×48؛ الإزاحة (-14, -14) تجعل
          // مركز مساحة اللمس مطابقًا تمامًا لمركز الشكل المرئي.
          offset: const Offset(-14, -14),
          child: SizedBox(
            width: 48,
            height: 48,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTap,
              child: const SizedBox.expand(),
            ),
          ),
        );
      },
      child: CompositedTransformTarget(
        link: _link,
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFD32F2F),
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white,
              width: 1.8,
            ),
          ),
          alignment: Alignment.center,
          child: const Text(
            '!',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w900,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}

class _QiblaTiltMessage extends StatelessWidget {
  const _QiblaTiltMessage({
    required this.dark,
    required this.onDismiss,
  });

  final bool dark;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final Color panelColor = dark ? const Color(0xFF173A32) : Colors.white;
    final Color borderColor = dark ? AppColors.gold : const Color(0xFFC7A655);
    final Color textColor = dark ? AppColors.cream : const Color(0xFF463116);
    final Color buttonColor = dark ? AppColors.gold : const Color(0xFF175E56);
    final Color buttonTextColor = dark ? AppColors.deepGreen : Colors.white;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
      decoration: BoxDecoration(
        color: panelColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            strings.qiblaTiltWarning,
            textAlign: TextAlign.center,
            textDirection:
                strings.isArabic ? TextDirection.rtl : TextDirection.ltr,
            style: TextStyle(
              color: textColor,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.bottomRight,
            child: TextButton(
              onPressed: onDismiss,
              style: TextButton.styleFrom(
                foregroundColor: buttonTextColor,
                backgroundColor: buttonColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                strings.ok,
                textDirection:
                    strings.isArabic ? TextDirection.rtl : TextDirection.ltr,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QiblaCalibrationButtonPainter extends CustomPainter {
  const _QiblaCalibrationButtonPainter({
    required this.gold,
    required this.indicatorColor,
    required this.heading,
  });

  final Color gold;
  final Color indicatorColor;
  final double? heading;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double s = math.min(size.width, size.height);
    final Paint ringPaint = Paint()
      ..color = gold
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // الحلقة الخارجية الرفيعة.
    canvas.drawCircle(
      center,
      s * 0.46,
      ringPaint..strokeWidth = s * 0.028,
    );

    // الحلقة الوسطى مع أربع علامات اتجاه.
    final double middleRadius = s * 0.265;
    canvas.drawCircle(
      center,
      middleRadius,
      ringPaint..strokeWidth = s * 0.042,
    );
    final Paint tickPaint = Paint()
      ..color = gold
      ..strokeWidth = s * 0.042
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 4; i++) {
      final double angle = i * math.pi / 2.0;
      final Offset inner = Offset(
        center.dx + math.sin(angle) * (middleRadius - s * 0.03),
        center.dy - math.cos(angle) * (middleRadius - s * 0.03),
      );
      final Offset outer = Offset(
        center.dx + math.sin(angle) * (middleRadius + s * 0.08),
        center.dy - math.cos(angle) * (middleRadius + s * 0.08),
      );
      canvas.drawLine(inner, outer, tickPaint);
    }

    // الحلقة الداخلية.
    final double innerRadius = s * 0.155;
    canvas.drawCircle(
      center,
      innerRadius,
      ringPaint..strokeWidth = s * 0.036,
    );

    // النقطة الخضراء الصغيرة جدًا والثابتة في المركز.
    canvas.drawCircle(
      center,
      s * 0.018,
      Paint()..color = indicatorColor,
    );

    // النقطة الحمراء المتحركة مع اتجاه الهاتف الفعلي.
    final double? headingValue = heading;
    if (headingValue != null) {
      final double rad = headingValue * math.pi / 180.0;
      final double indicatorRadius = s * 0.215;
      final Offset indicator = Offset(
        center.dx + math.sin(rad) * indicatorRadius,
        center.dy - math.cos(rad) * indicatorRadius,
      );
      canvas.drawCircle(
        indicator,
        s * 0.078,
        Paint()..color = const Color(0xFFFE0000),
      );
      canvas.drawCircle(
        indicator,
        s * 0.078,
        Paint()
          ..color = const Color(0xFFB3261E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.014,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _QiblaCalibrationButtonPainter oldDelegate) {
    return oldDelegate.gold != gold ||
        oldDelegate.indicatorColor != indicatorColor ||
        oldDelegate.heading != heading;
  }
}

class _QiblaCompassPainter extends CustomPainter {
  const _QiblaCompassPainter({
    required this.heading,
    required this.qiblaBearing,
    required this.aligned,
    required this.dark,
  });

  /// اتجاه الهاتف من الشمال الحقيقي بالدرجات (القراءة المصفّاة).
  final double heading;

  /// زاوية القبلة من الشمال الحقيقي بالدرجات.
  final double qiblaBearing;

  final bool aligned;
  final bool dark;

  static const Color _tealDark = Color(0xFF175E56);
  static const Color _tealLabel = Color(0xFF0E5E55);
  static const Color _darkDirectionLabel = AppColors.cream;
  static const Color _tealLight = Color(0xFF2B7870);
  static const Color _goldRing = Color(0xFFC7A655);
  static const Color _goldBadge = Color(0xFFCA9923);
  static const Color _kaabaGold = Color(0xFFC89829);
  static const Color _kaabaRed = Color(0xFFDF2B16);
  static const Color _centerRed = Color(0xFFFF2728);
  static const Color _centerRedBorder = Color(0xFF4A361B);
  static const Color _lavender = Color(0xFFDCDBE3);
  static const Color _bevelGray = Color(0xFFA6B2B2);
  static const Color _mandalaBase = Color(0xFFF8F6F9);
  static const Color _referenceBlack = Color(0xFF111111);
  static const Color _referenceRed = Color(0xFFD32F2F);

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) * 0.37;

    // قرص البوصلة يدور عكس اتجاه الهاتف، وعلامة الكعبة جزء منه.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-heading * math.pi / 180.0);
    _drawDial(canvas, radius);
    canvas.restore();

    // المؤشر الأخضر الكبير ثابت بالنسبة لواجهة الهاتف ويشير لأعلى نحو
    // النقطة المرجعية الثابتة على محيط البوصلة.
    _drawPointer(canvas, center, radius);

    // النقطة المرجعية الثابتة فوق محيط البوصلة في الأعلى، منفصلة عن علامة الكعبة.
    _drawReferencePoint(canvas, center, radius);
  }

  Offset _polar(Offset center, double radius, double angleDegrees) {
    final double radians = angleDegrees * math.pi / 180.0;
    return Offset(
      center.dx + radius * math.sin(radians),
      center.dy - radius * math.cos(radians),
    );
  }

  void _strokeCircle(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
    double strokeWidth,
  ) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
  }

  void _drawRotatedText(
    Canvas canvas,
    String text, {
    required double radius,
    required double angleDegrees,
    required TextStyle style,
  }) {
    final Offset position = _polar(Offset.zero, radius, angleDegrees);
    _drawRotatedTextAt(
      canvas,
      position,
      text,
      angleDegrees: angleDegrees,
      style: style,
    );
  }

  void _drawRotatedTextAt(
    Canvas canvas,
    Offset position,
    String text, {
    required double angleDegrees,
    required TextStyle style,
  }) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(position.dx, position.dy);
    canvas.rotate(angleDegrees * math.pi / 180.0);
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    canvas.restore();
  }

  void _drawDial(Canvas canvas, double radius) {
    // الحلقة الخارجية الداكنة والحافة المشطوفة.
    // في الوضع الداكن نستخدم لونًا ذهبيًا لتمييز الإطار عن الخلفية الداكنة.
    _strokeCircle(
      canvas,
      Offset.zero,
      radius,
      dark ? _goldRing : _tealDark,
      radius * 0.018,
    );
    _strokeCircle(
      canvas,
      Offset.zero,
      radius * 0.975,
      _bevelGray,
      radius * 0.015,
    );

    // الشريط الأبيض الخارجي (التدريجات) والحلقة الداخلية.
    canvas.drawCircle(
      Offset.zero,
      radius * 0.963,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset.zero,
      radius * 0.735,
      Paint()..color = _mandalaBase,
    );

    // الزخرفة الداخلية (الماندالا).
    _drawMandala(canvas, radius * 0.735);

    // الدائرة المتقطعة.
    _drawDashedCircle(canvas, radius * 0.575, _tealDark, radius * 0.008);

    // الحلقة الذهبية الداخلية وحلقة التدريجات الداخلية.
    _strokeCircle(canvas, Offset.zero, radius * 0.735, _goldRing, radius * 0.018);
    _strokeCircle(canvas, Offset.zero, radius * 0.885, _tealDark, radius * 0.016);

    // التدريجات: قصيرة كل درجتين، متوسطة كل 10، طويلة كل 30.
    final Paint tickPaint = Paint()
      ..color = _tealDark
      ..strokeCap = StrokeCap.round;
    for (int degree = 0; degree < 360; degree += 2) {
      final bool major = degree % 30 == 0;
      final bool medium = degree % 10 == 0;
      final double innerRadius = radius * 0.895;
      final double outerRadius = major
          ? radius * 0.958
          : (medium ? radius * 0.940 : radius * 0.920);
      final double radians = degree * math.pi / 180.0;
      final Offset direction = Offset(
        math.sin(radians),
        -math.cos(radians),
      );
      canvas.drawLine(
        direction * innerRadius,
        direction * outerRadius,
        tickPaint
          ..strokeWidth = major
              ? radius * 0.008
              : (medium ? radius * 0.006 : radius * 0.0035),
      );
    }

    // أرقام الدرجات كل 30 درجة.
    for (int degree = 0; degree < 360; degree += 30) {
      _drawRotatedText(
        canvas,
        '$degree',
        radius: radius * 0.810,
        angleDegrees: degree.toDouble(),
        style: TextStyle(
          color: _tealLabel,
          fontSize: radius * 0.066,
          fontWeight: FontWeight.w700,
          height: 1.0,
        ),
      );
    }

    // الجهات الثمانية حول الحلقة الخارجية.
    // في الوضع الداكن تصبح الحروف كريمية لتباين أوضح على الخلفية الداكنة،
    // مع إبقاء الحرف SE والأرقام على لونها الأصلي.
    final Color directionLabelColor = dark ? _darkDirectionLabel : _tealLabel;
    const List<String> labels = <String>[
      'N',
      'NE',
      'E',
      'SE',
      'S',
      'SW',
      'W',
      'NW',
    ];
    for (int index = 0; index < labels.length; index++) {
      final double degree = index * 45.0;
      if (index == 0) {
        final Offset badgeCenter = _polar(Offset.zero, radius * 1.08, degree);
        canvas.drawCircle(
          badgeCenter,
          radius * 0.078,
          Paint()..color = _goldBadge,
        );
        _drawRotatedTextAt(
          canvas,
          badgeCenter,
          'N',
          angleDegrees: degree,
          style: TextStyle(
            color: directionLabelColor,
            fontSize: radius * 0.080 + 1.0,
            fontWeight: FontWeight.w900,
            height: 1.0,
          ),
        );
      } else {
        final double labelFontSize =
            labels[index] == 'SE' ? radius * 0.072 : radius * 0.072 + 1.0;
        _drawRotatedText(
          canvas,
          labels[index],
          radius: radius * 1.085,
          angleDegrees: degree,
          style: TextStyle(
            color: labels[index] == 'SE' ? _tealLabel : directionLabelColor,
            fontSize: labelFontSize,
            fontWeight: FontWeight.w800,
            height: 1.0,
          ),
        );
      }
    }

    // علامة الكعبة مثبتة على القرص عند زاوية القبلة.
    _drawKaabaMarker(canvas, radius, qiblaBearing);
  }

  void _drawMandala(Canvas canvas, double radius) {
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: radius)),
    );

    final Paint petalFill = Paint()..color = _lavender;
    final Paint petalLine = Paint()
      ..color = Colors.white.withAlpha(210)
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.008;

    for (int index = 0; index < 16; index++) {
      canvas.save();
      canvas.rotate(index * (2 * math.pi / 16.0));
      final Path petal = Path()
        ..moveTo(0, -radius * 0.10)
        ..cubicTo(
          -radius * 0.18,
          -radius * 0.28,
          -radius * 0.16,
          -radius * 0.62,
          0,
          -radius * 0.86,
        )
        ..cubicTo(
          radius * 0.16,
          -radius * 0.62,
          radius * 0.18,
          -radius * 0.28,
          0,
          -radius * 0.10,
        )
        ..close();
      canvas.drawPath(petal, petalFill);
      canvas.drawPath(petal, petalLine);

      final Path innerPetal = Path()
        ..moveTo(0, -radius * 0.12)
        ..cubicTo(
          -radius * 0.10,
          -radius * 0.28,
          -radius * 0.09,
          -radius * 0.50,
          0,
          -radius * 0.68,
        )
        ..cubicTo(
          radius * 0.09,
          -radius * 0.50,
          radius * 0.10,
          -radius * 0.28,
          0,
          -radius * 0.12,
        )
        ..close();
      canvas.drawPath(
        innerPetal,
        Paint()..color = Colors.white.withAlpha(230),
      );
      canvas.drawCircle(
        Offset(0, -radius * 0.76),
        radius * 0.022,
        Paint()..color = const Color(0xFFF3E9D2),
      );
      canvas.restore();
    }

    final Paint secondaryLine = Paint()
      ..color = Colors.white.withAlpha(190)
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.006;
    for (int index = 0; index < 16; index++) {
      canvas.save();
      canvas.rotate((index + 0.5) * (2 * math.pi / 16.0));
      final Path petal = Path()
        ..moveTo(0, -radius * 0.18)
        ..cubicTo(
          -radius * 0.13,
          -radius * 0.32,
          -radius * 0.11,
          -radius * 0.52,
          0,
          -radius * 0.66,
        )
        ..cubicTo(
          radius * 0.11,
          -radius * 0.52,
          radius * 0.13,
          -radius * 0.32,
          0,
          -radius * 0.18,
        )
        ..close();
      canvas.drawPath(
        petal,
        Paint()..color = _lavender.withAlpha(180),
      );
      canvas.drawPath(petal, secondaryLine);
      canvas.restore();
    }
    canvas.restore();
  }

  void _drawDashedCircle(
    Canvas canvas,
    double radius,
    Color color,
    double strokeWidth,
  ) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    const int dashes = 72;
    final double step = 2 * math.pi / dashes;
    final double dashAngle = step * 0.55;
    final Rect rect = Rect.fromCircle(center: Offset.zero, radius: radius);
    for (int index = 0; index < dashes; index++) {
      canvas.drawArc(rect, index * step, dashAngle, false, paint);
    }
  }

  void _drawKaabaMarker(Canvas canvas, double radius, double bearingDegrees) {
    final Offset markerCenter =
        _polar(Offset.zero, radius * 1.0, bearingDegrees);
    final Offset lineStart =
        _polar(Offset.zero, radius * 0.90, bearingDegrees);
    final Offset lineEnd =
        _polar(Offset.zero, radius * 0.755, bearingDegrees);

    // خط أحمر رفيع يمتد من العلامة شعاعيًا نحو الداخل.
    canvas.drawLine(
      lineStart,
      lineEnd,
      Paint()
        ..color = _kaabaRed
        ..strokeWidth = radius * 0.008
        ..strokeCap = StrokeCap.round,
    );

    // الهالة الذهبية ذات الحافة الحمراء/البرتقالية.
    canvas.drawCircle(
      markerCenter,
      radius * 0.120,
      Paint()..color = _kaabaRed,
    );
    canvas.drawCircle(
      markerCenter,
      radius * 0.104,
      Paint()..color = _kaabaGold,
    );

    // مجسم الكعبة الصغير.
    canvas.save();
    canvas.translate(markerCenter.dx, markerCenter.dy);
    canvas.rotate(-0.18);
    final double unit = radius * 0.120;

    final Path frontFace = Path()
      ..moveTo(-unit * 0.62, -unit * 0.42)
      ..lineTo(unit * 0.10, -unit * 0.62)
      ..lineTo(unit * 0.10, unit * 0.58)
      ..lineTo(-unit * 0.62, unit * 0.38)
      ..close();
    canvas.drawPath(frontFace, Paint()..color = const Color(0xFF0A0A0A));

    final Path sideFace = Path()
      ..moveTo(unit * 0.10, -unit * 0.62)
      ..lineTo(unit * 0.66, -unit * 0.38)
      ..lineTo(unit * 0.66, unit * 0.38)
      ..lineTo(unit * 0.10, unit * 0.58)
      ..close();
    canvas.drawPath(sideFace, Paint()..color = const Color(0xFF2B2F33));

    final Path topFace = Path()
      ..moveTo(-unit * 0.62, -unit * 0.42)
      ..lineTo(-unit * 0.14, -unit * 0.68)
      ..lineTo(unit * 0.46, -unit * 0.56)
      ..lineTo(unit * 0.10, -unit * 0.62)
      ..close();
    canvas.drawPath(topFace, Paint()..color = const Color(0xFF1C1F22));

    // الحزام الذهبي.
    final Path band = Path()
      ..moveTo(-unit * 0.62, -unit * 0.22)
      ..lineTo(unit * 0.10, -unit * 0.42)
      ..lineTo(unit * 0.66, -unit * 0.18)
      ..lineTo(unit * 0.66, -unit * 0.04)
      ..lineTo(unit * 0.10, -unit * 0.28)
      ..lineTo(-unit * 0.62, -unit * 0.08)
      ..close();
    canvas.drawPath(band, Paint()..color = const Color(0xFFF1C453));

    // تفاصيل ذهبية صغيرة (الباب وزخارف الحزام).
    canvas.drawRect(
      Rect.fromLTWH(-unit * 0.10, unit * 0.02, unit * 0.20, unit * 0.28),
      Paint()..color = const Color(0xFFE8B83E),
    );
    final Paint detailPaint = Paint()..color = const Color(0xFFF6DC8E);
    for (int index = 0; index < 3; index++) {
      canvas.drawRect(
        Rect.fromLTWH(
          unit * (0.20 + index * 0.12),
          -unit * (0.22 - index * 0.055),
          unit * 0.055,
          unit * 0.12,
        ),
        detailPaint,
      );
    }
    canvas.restore();
  }

  void _drawPointer(Canvas canvas, Offset center, double radius) {
    // إطار المؤشر الدائري.
    _strokeCircle(canvas, center, radius * 0.39, _tealDark, radius * 0.022);
    _strokeCircle(
      canvas,
      center,
      radius * 0.36,
      Colors.white.withAlpha(200),
      radius * 0.006,
    );

    // شكل القطرة الكبير ثابت في اتجاه أعلى الشاشة.
    final double tipY = center.dy - radius * 0.56;
    final Path teardrop = Path()
      ..moveTo(center.dx, tipY)
      ..cubicTo(
        center.dx + radius * 0.10,
        center.dy - radius * 0.28,
        center.dx + radius * 0.31,
        center.dy - radius * 0.10,
        center.dx + radius * 0.30,
        center.dy + radius * 0.10,
      )
      ..cubicTo(
        center.dx + radius * 0.29,
        center.dy + radius * 0.30,
        center.dx + radius * 0.14,
        center.dy + radius * 0.37,
        center.dx,
        center.dy + radius * 0.37,
      )
      ..cubicTo(
        center.dx - radius * 0.14,
        center.dy + radius * 0.37,
        center.dx - radius * 0.29,
        center.dy + radius * 0.30,
        center.dx - radius * 0.30,
        center.dy + radius * 0.10,
      )
      ..cubicTo(
        center.dx - radius * 0.31,
        center.dy - radius * 0.10,
        center.dx - radius * 0.10,
        center.dy - radius * 0.28,
        center.dx,
        tipY,
      )
      ..close();
    canvas.drawPath(teardrop, Paint()..color = _tealDark);

    // الوجه الأفتح على الجانب الأيمن.
    canvas.save();
    canvas.clipPath(teardrop);
    final Path facet = Path()
      ..moveTo(center.dx, tipY)
      ..lineTo(center.dx + radius * 0.35, center.dy - radius * 0.05)
      ..lineTo(center.dx + radius * 0.35, center.dy + radius * 0.40)
      ..lineTo(center.dx + radius * 0.05, center.dy + radius * 0.40)
      ..close();
    canvas.drawPath(facet, Paint()..color = _tealLight);
    canvas.restore();

    // القرص الفاتح في المركز.
    canvas.drawCircle(
      center,
      radius * 0.160,
      Paint()..color = _lavender,
    );
    _strokeCircle(
      canvas,
      center,
      radius * 0.160,
      Colors.white,
      radius * 0.012,
    );

    // الدائرة المركزية: حمراء قبل الاصطفاف، خضراء بلون المؤشر مع صح أبيض بعده.
    final double statusRadius = radius * 0.078;
    final Color statusColor = aligned ? _tealDark : _centerRed;
    canvas.drawCircle(
      center,
      statusRadius,
      Paint()..color = statusColor,
    );
    _strokeCircle(
      canvas,
      center,
      statusRadius,
      aligned ? const Color(0xFF0E3E38) : _centerRedBorder,
      radius * 0.016,
    );
    if (aligned) {
      final Paint checkPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.016
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final Path checkPath = Path()
        ..moveTo(
          center.dx - statusRadius * 0.48,
          center.dy + statusRadius * 0.02,
        )
        ..lineTo(
          center.dx - statusRadius * 0.12,
          center.dy + statusRadius * 0.36,
        )
        ..lineTo(
          center.dx + statusRadius * 0.52,
          center.dy - statusRadius * 0.34,
        );
      canvas.drawPath(checkPath, checkPaint);
    }
  }

  void _drawReferencePoint(Canvas canvas, Offset center, double radius) {
    final Offset point = Offset(center.dx, center.dy - radius * 1.23);
    final Color fillColor = aligned ? _referenceRed : _referenceBlack;
    final Color borderColor =
        aligned ? const Color(0xFF8B1A1A) : const Color(0xFF000000);
    // حد فاتح رفيع يفصل النقطة عن القرص.
    _strokeCircle(
      canvas,
      point,
      radius * 0.045,
      Colors.white.withAlpha(220),
      radius * 0.010,
    );
    canvas.drawCircle(
      point,
      radius * 0.043,
      Paint()..color = fillColor,
    );
    _strokeCircle(
      canvas,
      point,
      radius * 0.043,
      borderColor,
      radius * 0.008,
    );
  }

  @override
  bool shouldRepaint(covariant _QiblaCompassPainter oldDelegate) {
    return oldDelegate.heading != heading ||
        oldDelegate.qiblaBearing != qiblaBearing ||
        oldDelegate.aligned != aligned ||
        oldDelegate.dark != dark;
  }
}
