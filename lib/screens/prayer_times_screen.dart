import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../app.dart';
import '../l10n/app_strings.dart';
import '../models/adhan_voice.dart';
import '../models/prayer_times.dart';
import '../services/adhan_scheduler.dart';
import '../services/date_formatter.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/location_controls.dart';

/// شاشة مواقيت الصلاة اليومية: الموقع والتاريخ ومواقيت الصلوات الخمسة.
/// وبوضع [embeddedSettings] تعرض أقسام الإعدادات المنقولة للإعدادات
/// العامة («المكان وطريقة حساب الصلاة» و«إعدادات الصلاة
/// المتقدمة») من غير Scaffold، عشان تتحط جوه مستطيل الإعدادات.
class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key, this.embeddedSettings = false});

  final bool embeddedSettings;

  @override
  State<PrayerTimesScreen> createState() => PrayerTimesScreenState();
}

class PrayerTimesScreenState extends State<PrayerTimesScreen>
    with WidgetsBindingObserver {
  bool _expanded = false;
  bool _advancedExpanded = false;
  Map<String, bool> _adhanPermissions = const <String, bool>{};
  bool _permissionsExpanded = false;

  /// يعيد بناء الصفحة دوريًا عشان تمييز «الصلاة القادمة» يتنقل
  /// للصلاة اللي بعدها لو الصفحة فضلت مفتوحة وقت دخول الصلاة.
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refreshAdhanPermissions());
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // الرجوع من صفحة إعدادات إذن: إعادة فحص فورية.
      unawaited(_refreshAdhanPermissions());
    }
  }

  Future<void> _refreshAdhanPermissions() async {
    final Map<String, bool> result =
        await AdhanScheduler.checkPermissions();
    if (mounted && result.isNotEmpty) {
      setState(() => _adhanPermissions = result);
    }
  }
  final AudioPlayer _previewPlayer = AudioPlayer();
  bool _previewPlaying = false;
  String? _previewAsset;
  int _previewGeneration = 0;
  final Map<String, String> _previewFileCache = <String, String>{};

  @override
  void dispose() {
    _clockTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _previewPlayer.dispose();
    super.dispose();
  }

  /// نسخة ملف مؤقتة من أصل صوتي مقروء عبر rootBundle.
  ///
  /// setAsset في just_audio يقرأ الأصل من APK المثبت على الهاتف مباشرة،
  /// فأصل أُضيف بعد آخر تثبيت كامل (زي أصوات الإقامة) يفشل تشغيله رغم
  /// وجوده في حزمة الأصول الحالية وسلامة ملفه، وإعادة تشغيل التطبيق
  /// وحدها لا تصلح ده. rootBundle يقرأ الحزمة الحالية، فالتشغيل من
  /// نسخة ملف مؤقتة يتجاوز المشكلة.
  Future<String> _previewFileForAsset(String asset) async {
    final String? cached = _previewFileCache[asset];
    if (cached != null && await File(cached).exists()) {
      return cached;
    }
    final data = await rootBundle.load(asset);
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    final Directory tempDir = await getTemporaryDirectory();
    final String safeName = asset.replaceAll('/', '_');
    final File file = File(
      '${tempDir.path}/preview_${bytes.length}_$safeName',
    );
    if (!await file.exists() || await file.length() != bytes.length) {
      await file.writeAsBytes(bytes, flush: true);
    }
    _previewFileCache[asset] = file.path;
    return file.path;
  }

  /// تشغيل معاينة صوتية من الأول بالمستوى المطلوب.
  Future<void> _playPreview(String asset, {double volume = 0.8}) async {
    final int generation = ++_previewGeneration;
    try {
      await _previewPlayer.stop();
      await _previewPlayer.setVolume(volume.clamp(0.35, 1.0));
      try {
        await _previewPlayer.setAsset(asset);
      } catch (_) {
        // الأصل مش في APK المثبت بعد، لكنه في حزمة الأصول الحالية:
        // نشغّله من نسخة ملف مؤقتة بدل إعلان الفشل.
        final String filePath = await _previewFileForAsset(asset);
        await _previewPlayer.stop();
        await _previewPlayer.setFilePath(filePath);
      }
      if (generation != _previewGeneration) {
        return;
      }
      await _previewPlayer.seek(Duration.zero);
      if (mounted) {
        setState(() {
          _previewPlaying = true;
          _previewAsset = asset;
        });
      }
      unawaited(
        _previewPlayer.play().then((_) {
          if (mounted &&
              generation == _previewGeneration &&
              _previewAsset == asset) {
            setState(() => _previewPlaying = false);
          }
        }),
      );
    } catch (error) {
      // طلب معاينة أحدث حل محل ده، ففشله مش خطأ يظهر للمستخدم.
      if (generation != _previewGeneration) {
        return;
      }
      debugPrint('Preview playback failed for $asset: $error');
      if (mounted) {
        setState(() => _previewPlaying = false);
        final bool isArabic = AppStrings.of(context).isArabic;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic
                  ? 'تعذر تشغيل الصوت، أعد تشغيل التطبيق بالكامل وحاول تاني'
                  : 'Could not play the sound, fully restart the app and try again',
            ),
          ),
        );
      }
    }
  }

  /// إيقاف المعاينة الصوتية فورًا.
  Future<void> _stopPreview() async {
    _previewGeneration++;
    try {
      await _previewPlayer.stop();
    } catch (_) {}
    if (mounted) {
      setState(() => _previewPlaying = false);
    }
  }

  /// زر تشغيل/إيقاف واضح: يدوس يشغّل، يدوس تاني يسكت فورًا.
  Widget _playStopButton({
    required BuildContext context,
    required String? asset,
    double volume = 0.8,
  }) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isArabic = AppStrings.of(context).isArabic;
    final bool playing = _previewPlaying && asset != null && _previewAsset == asset;
    return IconButton.filled(
      onPressed: asset == null
          ? null
          : () {
              if (playing) {
                unawaited(_stopPreview());
              } else {
                unawaited(_playPreview(asset, volume: volume));
              }
            },
      tooltip: playing
          ? (isArabic ? 'إيقاف' : 'Stop')
          : (isArabic ? 'استماع' : 'Listen'),
      style: IconButton.styleFrom(
        backgroundColor: playing ? colors.error : colors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(36, 36),
        maximumSize: const Size(36, 36),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
      icon: Icon(
        playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
        size: 19,
      ),
    );
  }
  int _selectedPrayer = 0;

  /// لقطة إعدادات الفرض المفتوح في الإعدادات المتقدمة وقت دخوله،
  /// عشان عند الخروج منه نسأل المستخدم لو عدّل حاجة فعلًا:
  /// يطبقها على باقي الصلوات الخمس ولا يسيب كل فرض بإعداداته.
  Map<String, dynamic>? _advancedSnapshot;
  int _advancedSnapshotPrayer = -1;
  bool _applyPromptShowing = false;
  bool _allowAdvancedPop = false;

  String _utcLabel(int minutes) {
    final String sign = minutes < 0 ? '-' : '+';
    final int absMinutes = minutes.abs();
    final String hours = (absMinutes ~/ 60).toString().padLeft(2, '0');
    final String mins = (absMinutes % 60).toString().padLeft(2, '0');
    return 'UTC $sign$hours:$mins';
  }

  Future<void> _showPlaceHelp(BuildContext context) async {
    final AppStrings strings = AppStrings.of(context);
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(strings.placeHelpTitle),
          content: Text(strings.placeHelpBody),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(strings.close),
            ),
          ],
        );
      },
    );
  }

  Future<void> _changeRegion(BuildContext context) async {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    await showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.my_location_rounded),
                title: Text(strings.refreshLocation),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  runLocationRefresh(context);
                },
              ),
              if (state.hasLocation)
                ListTile(
                  leading: const Icon(Icons.edit_rounded),
                  title: Text(strings.manualLocationName),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    showManualLocationDialog(context);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _editCustomAngles(BuildContext context) async {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    double fajr = state.customFajrAngle;
    double isha = state.customIshaAngle;
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            Widget angleRow(
              String label,
              double value,
              ValueChanged<double> onChanged,
            ) {
              return Row(
                children: <Widget>[
                  Expanded(child: Text(label)),
                  IconButton(
                    onPressed: value <= 0
                        ? null
                        : () => setDialogState(() => onChanged(value - 0.5)),
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                  ),
                  SizedBox(
                    width: 86,
                    child: Text(
                      '${value.toStringAsFixed(1)} ${strings.degreesLabel}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    onPressed: value >= 30
                        ? null
                        : () => setDialogState(() => onChanged(value + 0.5)),
                    icon: const Icon(Icons.add_circle_outline_rounded),
                  ),
                ],
              );
            }

            return AlertDialog(
              title: Text(strings.customAnglesTitle),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  angleRow(
                    strings.fajrAngleLabel,
                    fajr,
                    (double v) => fajr = v,
                  ),
                  angleRow(
                    strings.ishaAngleLabel,
                    isha,
                    (double v) => isha = v,
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(strings.cancel),
                ),
                FilledButton(
                  onPressed: () {
                    state.setCustomAngles(fajrAngle: fajr, ishaAngle: isha);
                    state.setCalculationMethod(CalculationMethod.custom);
                    Navigator.of(dialogContext).pop();
                  },
                  child: Text(strings.save),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _bigDropdownButton({
    required BuildContext context,
    required String label,
  }) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.primary.withAlpha(90)),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.arrow_drop_down_rounded, color: colors.primary, size: 20),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 14,
                height: 1.3,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 24),
        ],
      ),
    );
  }

  Widget _placeAndMethodSection(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isArabic = strings.isArabic;
    final int currentOffset = state.effectiveUtcOffsetMinutes;
    final bool currentDst = state.dstEnabled;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.gold.withAlpha(80)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _sectionHeader(
            context: context,
            title: strings.placeAndMethodTitle,
            icon: Icons.public_rounded,
            expanded: _expanded,
            onTap: () => setState(() => _expanded = !_expanded),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '${strings.placeLabel}: ${state.locationLabel(strings)}',
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 14.5,
                            height: 1.3,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _showPlaceHelp(context),
                        tooltip: strings.placeHelpTitle,
                        icon: Icon(
                          Icons.help_outline_rounded,
                          color: colors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '${strings.timeZoneLabel}:',
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 14.5,
                            height: 1.3,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      PopupMenuButton<int>(
                        initialValue: currentOffset,
                        onSelected: (int value) {
                          state.setTimeZoneAndDst(
                            offsetMinutes: value,
                            dst: currentDst,
                          );
                        },
                        itemBuilder: (BuildContext context) {
                          return <PopupMenuEntry<int>>[
                            for (int m = -720; m <= 840; m += 30)
                              PopupMenuItem<int>(
                                value: m,
                                child: Text(_utcLabel(m)),
                              ),
                          ];
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primary,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                _utcLabel(currentOffset),
                                style: TextStyle(
                                  color: colors.onPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Icon(
                                Icons.arrow_drop_down_rounded,
                                color: colors.onPrimary,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          strings.dstLabel,
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 14.5,
                            height: 1.3,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        currentDst
                            ? (isArabic ? 'مفعّل' : 'On')
                            : (isArabic ? 'مقفول' : 'Off'),
                        style: TextStyle(
                          color: currentDst
                              ? colors.primary
                              : colors.onSurfaceVariant,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Switch(
                        value: currentDst,
                        activeThumbColor: Colors.white,
                        activeTrackColor: colors.primary,
                        inactiveThumbColor: Colors.white,
                        inactiveTrackColor: colors.outlineVariant,
                        onChanged: (bool value) {
                          state.setTimeZoneAndDst(
                            offsetMinutes: currentOffset,
                            dst: value,
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.bronze,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => _changeRegion(context),
                    child: Text(
                      strings.changeRegion,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    strings.methodLabel,
                    style: TextStyle(
                      color: colors.primary,
                      fontSize: 14.5,
                      height: 1.3,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    strings.methodSubtitle,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  PopupMenuButton<CalculationMethod>(
                    initialValue: state.calculationMethod,
                    onSelected: (CalculationMethod method) {
                      if (method == CalculationMethod.custom) {
                        _editCustomAngles(context);
                      } else {
                        state.setCalculationMethod(method);
                      }
                    },
                    itemBuilder: (BuildContext context) {
                      final List<PopupMenuEntry<CalculationMethod>> items =
                          <PopupMenuEntry<CalculationMethod>>[];
                      for (
                        int i = 0;
                        i < CalculationMethod.values.length;
                        i++
                      ) {
                        final CalculationMethod method =
                            CalculationMethod.values[i];
                        items.add(
                          PopupMenuItem<CalculationMethod>(
                            value: method,
                            child: Text(
                              isArabic ? method.nameAr : method.nameEn,
                            ),
                          ),
                        );
                        if (i < CalculationMethod.values.length - 1) {
                          items.add(const PopupMenuDivider(height: 1));
                        }
                      }
                      return items;
                    },
                    child: _bigDropdownButton(
                      context: context,
                      label: isArabic
                          ? state.calculationMethod.nameAr
                          : state.calculationMethod.nameEn,
                    ),
                  ),
                  if (state.calculationMethod == CalculationMethod.custom)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              '${strings.fajrAngleLabel} ${state.customFajrAngle.toStringAsFixed(1)}، '
                              '${strings.ishaAngleLabel} ${state.customIshaAngle.toStringAsFixed(1)}',
                              style: TextStyle(
                                color: colors.onSurfaceVariant,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _editCustomAngles(context),
                            child: Text(strings.editCustomAngles),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 18),
                  Text(
                    strings.madhabLabel,
                    style: TextStyle(
                      color: colors.primary,
                      fontSize: 14.5,
                      height: 1.3,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    strings.madhabSubtitle,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  PopupMenuButton<AsrMadhab>(
                    initialValue: state.asrMadhab,
                    onSelected: state.setAsrMadhab,
                    itemBuilder: (BuildContext context) {
                      return <PopupMenuEntry<AsrMadhab>>[
                        PopupMenuItem<AsrMadhab>(
                          value: AsrMadhab.shafiiMalikiHanbali,
                          child: Text(strings.asrStandard),
                        ),
                        const PopupMenuDivider(height: 1),
                        PopupMenuItem<AsrMadhab>(
                          value: AsrMadhab.hanafi,
                          child: Text(strings.asrHanafi),
                        ),
                      ];
                    },
                    child: _bigDropdownButton(
                      context: context,
                      label: state.asrMadhab == AsrMadhab.hanafi
                          ? strings.asrHanafi
                          : strings.asrStandard,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    strings.manualAdjustmentLabel,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 14.5,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  for (final Prayer prayer in Prayer.values)
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            isArabic ? prayer.nameAr : prayer.nameEn,
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 14,
                              height: 1.3,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: state.prayerAdjustment(prayer) <= -60
                              ? null
                              : () => state.setPrayerAdjustment(
                                  prayer,
                                  state.prayerAdjustment(prayer) - 1,
                                ),
                          icon: const Icon(
                            Icons.remove_circle_outline_rounded,
                          ),
                          color: colors.primary,
                        ),
                        SizedBox(
                          width: 76,
                          child: Text(
                            '${state.prayerAdjustment(prayer) > 0 ? '+' : ''}${state.prayerAdjustment(prayer)} ${strings.minutesShort}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: state.prayerAdjustment(prayer) >= 60
                              ? null
                              : () => state.setPrayerAdjustment(
                                  prayer,
                                  state.prayerAdjustment(prayer) + 1,
                                ),
                          icon: const Icon(Icons.add_circle_outline_rounded),
                          color: colors.primary,
                        ),
                      ],
                    ),
                  const SizedBox(height: 8),
                  Text(
                    strings.prayerMethodNoteGeneral,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ===== قسم الأذان =====

  static const List<_AdhanTheme> _adhanThemes = <_AdhanTheme>[
    _AdhanTheme('default', 'المظهر الافتراضي — جامع وقت الغروب', 'Default — mosque at sunset', 'assets/adhan_themes/default.jpg'),
    _AdhanTheme('makkah_madinah', 'مكة المكرمة — الكعبة المشرفة', 'Makkah — the Holy Kaaba', 'assets/adhan_themes/makkah_madinah.jpg'),
    _AdhanTheme('madinah', 'المدينة المنورة — المسجد النبوي', 'Madinah — the Prophet Mosque', 'assets/adhan_themes/madinah.jpg'),
    _AdhanTheme('islamic', 'مجموعة إسلامية — جامع الشيخ زايد', 'Islamic collection — Sheikh Zayed Mosque', 'assets/adhan_themes/islamic.jpg'),
    _AdhanTheme('roses', 'ورود رائعة', 'Beautiful roses', 'assets/adhan_themes/roses.jpg'),
    _AdhanTheme('sunrise_sunset', 'شروق وغروب', 'Sunrise and sunset', 'assets/adhan_themes/sunrise_sunset.jpg'),
    _AdhanTheme('universe', 'الكون البديع', 'The wondrous universe', 'assets/adhan_themes/universe.jpg'),
    _AdhanTheme('mountains', 'جبال وطبيعة', 'Mountains and nature', 'assets/adhan_themes/mountains.jpg'),
    _AdhanTheme('birds', 'طيور وحيوانات', 'Birds and animals', 'assets/adhan_themes/birds.jpg'),
    _AdhanTheme('sea', 'عالم البحار', 'World of the seas', 'assets/adhan_themes/sea.jpg'),
  ];

  static const List<List<String>> _sunriseSounds = <List<String>>[
    <String>['صوت عصفور 1', 'Bird sound 1'],
    <String>['صوت عصفور 2', 'Bird sound 2'],
    <String>['صوت تنبيه دخول الأذان', 'Adhan entry alert sound'],
    <String>['صوت تنبيه يا رب متكرر', 'Ya Rabb repeated alert'],
    <String>['صوت تنبيه يا رب', 'Ya Rabb alert'],
    <String>['صوت تنبيه نور', 'Noor alert sound'],
    <String>['صوت تنبيه دقة باب', 'Door knock alert sound'],
  ];

  static const List<String> _sunriseAssets = <String>[
    'assets/sunrise/bird_1.mp3',
    'assets/sunrise/bird_2.mp3',
    'assets/sunrise/adhan_entry.mp3',
    'assets/sunrise/ya_rabb_repeated.mp3',
    'assets/sunrise/ya_rabb.mp3',
    'assets/sunrise/noor.mp3',
    'assets/sunrise/door_knock.mp3',
  ];

  /// أصوات الدعاء بعد الأذان.
  /// دعاء ما بعد الأذان: اختيار واحد فقط بطلب المستخدم.
  static const String _duaAsset = 'assets/dua/shaarawy_short.mp3';

  /// أصوات الإقامة الشغالة بس، بطلب صاحب التطبيق: اللي ما لوش
  /// ملف حقيقي اتشال من القائمة. الحصري 1 مقصوص منه
  /// «قد قامت الصلاة، قد قامت الصلاة» بس من إقامته الكاملة.
  static const List<List<String>> _iqamaSounds = <List<String>>[
    <String>['الحصري 1 - قد قامت الصلاة', 'Al-Hussary 1 - Qad qamat as-salah'],
    <String>['مشاري العفاسي كاملة', 'Mishary Alafasy full'],
  ];

  static const List<String> _iqamaAssets = <String>[
    'assets/iqama/hussary_qad_qamat_v2.mp3',
    'assets/iqama/alafasy_full.mp3',
  ];

  /// أوقات تنبيه صلاة الضحى.
  static const List<List<String>> _duhaTimes = <List<String>>[
    <String>['بعد الشروق بـ20 دقيقة', '20 minutes after sunrise'],
    <String>['قبل الظهر بساعة', 'One hour before Dhuhr'],
    <String>['قبل الظهر بساعتين', 'Two hours before Dhuhr'],
  ];

  /// أصوات تنبيه صلاة الضحى (الأول بدون صوت).
  static const List<List<String>> _duhaSounds = <List<String>>[
    <String>['بدون صوت', 'No sound'],
    <String>['سورة ص - الآية 18', 'Surah Sad - ayah 18'],
    <String>['سورة الضحى - الآيات 1-3', 'Surah Ad-Duha - ayahs 1-3'],
  ];

  static const List<String?> _duhaAssets = <String?>[
    null,
    'assets/duha/sad_18.mp3',
    'assets/duha/duha_1_3.mp3',
  ];

  static final List<List<String>> _muezzins = <List<String>>[
    for (final AdhanVoice voice in AdhanVoices.all)
      <String>[voice.nameAr, voice.nameEn],
  ];

  static const List<List<String>> _preparationSounds = <List<String>>[
    <String>['تجهزوا للصلاة يا عباد الله', 'Prepare for prayer, O servants of Allah'],
    <String>['اقتربت الصلاة فاستعدوا', 'Prayer is near, get ready'],
    <String>['حي على الصلاة', 'Come to prayer'],
    <String>['توضأ واستعد للصلاة', 'Make wudu and prepare for prayer'],
  ];

  /// صوت التذكير قبل الأذان: واحد بس لكل فرض، بصوت بشري
  /// (ملفات مؤذني المنشورة في مستودع SalaTime، انظر
  /// assets/reminders/REMINDERS_SOURCE.md)، والصوت بينطق
  /// «اقتربت صلاة الفرض» فالكتابة زي النطق بالظبط.
  /// «صلاة … بعد قليل» و«الصلاة خير من النوم» اتلغوا
  /// من الاختيارات بطلب صاحب التطبيق.
  static const List<String> _reminderAssets = <String>[
    'assets/reminders/approaching_fajr.mp3', // اقتربت صلاة الفجر
    'assets/reminders/approaching_dhuhr.mp3', // اقتربت صلاة الظهر
    'assets/reminders/approaching_asr.mp3', // اقتربت صلاة العصر
    'assets/reminders/approaching_maghrib.mp3', // اقتربت صلاة المغرب
    'assets/reminders/approaching_isha.mp3', // اقتربت صلاة العشاء
  ];

  static const List<List<String>> _reminderSounds = <List<String>>[
    <String>['اقتربت صلاة الفجر', 'Fajr prayer is approaching'],
    <String>['اقتربت صلاة الظهر', 'Dhuhr prayer is approaching'],
    <String>['اقتربت صلاة العصر', 'Asr prayer is approaching'],
    <String>['اقتربت صلاة المغرب', 'Maghrib prayer is approaching'],
    <String>['اقتربت صلاة العشاء', 'Isha prayer is approaching'],
  ];

  bool _adhanBool(AppState state, String key, bool fallback) {
    final dynamic value = state.adhanSettings[key];
    return value is bool ? value : fallback;
  }

  int _adhanInt(AppState state, String key, int fallback) {
    final dynamic value = state.adhanSettings[key];
    return value is num ? value.toInt() : fallback;
  }

  double _adhanDouble(AppState state, String key, double fallback) {
    final dynamic value = state.adhanSettings[key];
    return value is num ? value.toDouble() : fallback;
  }

  String _adhanString(AppState state, String key, String fallback) {
    final dynamic value = state.adhanSettings[key];
    return value is String && value.isNotEmpty ? value : fallback;
  }

  _AdhanTheme _themeById(String id) {
    for (final _AdhanTheme theme in _adhanThemes) {
      if (theme.id == id) {
        return theme;
      }
    }
    return _adhanThemes.first;
  }

  /// المظهر العام: الافتراضي لأي فرض ما اختارش مظهره بنفسه.
  _AdhanTheme _currentTheme(AppState state) {
    return _themeById(_adhanString(state, 'theme', 'default'));
  }

  /// مظهر أذان فرض بعينه: اختيار الفرض نفسه من إعداداته المتقدمة
  /// (مفتاح p_<prayer>_theme)، ولو ما اختارش يبقى المظهر العام.
  _AdhanTheme _themeForPrayer(AppState state, Prayer prayer) {
    final String id = _adhanString(state, 'p_${prayer.name}_theme', '');
    if (id.isEmpty) {
      return _currentTheme(state);
    }
    return _themeById(id);
  }


  AdhanVoice _selectedVoice(AppState state) {
    final dynamic raw = state.adhanSettings['voiceId'];
    if (raw is String && raw.isNotEmpty) {
      return AdhanVoices.byId(raw);
    }
    final int index = _adhanInt(state, 'allMuezzin', 0);
    return AdhanVoices.all[index.clamp(0, AdhanVoices.all.length - 1)];
  }

  Widget _sectionHeader({
    required BuildContext context,
    required String title,
    required IconData icon,
    required bool expanded,
    required VoidCallback onTap,
  }) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isRtl = Directionality.of(context) == TextDirection.rtl;
    return Material(
      color: colors.primary,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: <Widget>[
              Icon(icon, color: colors.onPrimary, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: colors.onPrimary,
                    fontSize: 15.5,
                    height: 1.3,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Icon(
                expanded
                    ? Icons.keyboard_arrow_down_rounded
                    : (isRtl
                          ? Icons.chevron_right_rounded
                          : Icons.chevron_left_rounded),
                color: colors.onPrimary,
                size: 26,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _themeArt(_AdhanTheme theme, {double iconSize = 64}) {
    return Image.asset(
      theme.asset,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
    );
  }

  void _openAdhanScene(BuildContext context, _AdhanTheme theme) {
    final AppState state = AppScope.of(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext routeContext) => _AdhanSceneScreen(
          theme: theme,
          art: _themeArt(theme, iconSize: 150),
          voice: _selectedVoice(state),
          volume: _adhanDouble(state, 'volume', 0.7),
        ),
      ),
    );
  }

  Widget _switchRow({
    required BuildContext context,
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isArabic = AppStrings.of(context).isArabic;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: colors.primary,
              fontSize: 14,
              height: 1.3,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: value ? colors.primary : colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: value ? colors.primary : colors.outlineVariant,
            ),
          ),
          child: Text(
            value ? (isArabic ? 'مفعّل' : 'On') : (isArabic ? 'مقفول' : 'Off'),
            style: TextStyle(
              color: value ? colors.onPrimary : colors.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Switch(
          value: value,
          activeThumbColor: Colors.white,
          activeTrackColor: colors.primary,
          inactiveThumbColor: Colors.white,
          inactiveTrackColor: colors.outlineVariant,
          onChanged: onChanged,
        ),
      ],
      ),
    );
  }

  Widget _choiceDropdown({
    required BuildContext context,
    required String label,
    required List<List<String>> options,
    required int selected,
    required bool isArabic,
    required ValueChanged<int> onSelected,
    ValueChanged<int>? onPreview,
    String? previewAsset,
    double previewVolume = 0.8,
    bool showPlayStop = false,
  }) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final int safe = selected.clamp(0, options.length - 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: colors.primary,
                  fontSize: 14.5,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (showPlayStop)
              _playStopButton(
                context: context,
                asset: previewAsset,
                volume: previewVolume,
              ),
          ],
        ),
        const SizedBox(height: 8),
        PopupMenuButton<int>(
          initialValue: safe,
          onSelected: (int i) {
            onSelected(i);
            onPreview?.call(i);
          },
          itemBuilder: (BuildContext context) {
            final List<PopupMenuEntry<int>> items = <PopupMenuEntry<int>>[];
            for (int i = 0; i < options.length; i++) {
              items.add(
                PopupMenuItem<int>(
                  value: i,
                  child: Text(isArabic ? options[i][0] : options[i][1]),
                ),
              );
              if (i < options.length - 1) {
                items.add(const PopupMenuDivider(height: 1));
              }
            }
            return items;
          },
          child: _bigDropdownButton(
            context: context,
            label: isArabic ? options[safe][0] : options[safe][1],
          ),
        ),
      ],
    );
  }

  Widget _volumeRow({
    required BuildContext context,
    required String label,
    required double value,
    required ValueChanged<double> onChanged,
    String? previewAsset,
  }) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: colors.primary,
                  fontSize: 14.5,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (previewAsset != null)
              _playStopButton(
                context: context,
                asset: previewAsset,
                volume: value,
              ),
          ],
        ),
        Slider(
          value: value.clamp(0.0, 1.0),
          onChanged: (double v) {
            onChanged(v);
            // لو المعاينة شغالة، المستوى يتغير لحظيًا مع حركة الإصبع.
            unawaited(_previewPlayer.setVolume(v.clamp(0.0, 1.0)));
          },
          onChangeEnd: (double v) {
            // عند ترك الشريط: الأذان يشتغل من الأول بالمستوى الجديد.
            if (previewAsset != null) {
              unawaited(_playPreview(previewAsset, volume: v));
            }
          },
        ),
      ],
    );
  }

  /// بطاقة إعدادات بعنوان مميز، زي بطاقات «إعدادات بعد الأذان» و«إعدادات الإقامة».
  Widget _settingsCard({
    required BuildContext context,
    required String title,
    required List<Widget> children,
  }) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            color: colors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              title,
              style: TextStyle(
                color: colors.onPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  /// تنبيه صغير هادي لأذونات الأذان، بيظهر بس لو إذن ناقص
  /// أو اتقفل، والضغط عليه يفتح نفس خطوات شاشة أذونات
  /// معالج الإعداد، وكل خطوة زرار يودي لمكانها.
  Widget _adhanPermissionsCard(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isArabic = strings.isArabic;
    String t(String ar, String en) => isArabic ? ar : en;
    if (!_adhanBool(state, 'adhanEnabled', true)) {
      return const SizedBox.shrink();
    }
    final List<List<Object>> steps = <List<Object>>[
      <Object>['notifications', t('إذن الإشعارات', 'Notifications permission'), t('عشان إشعار الأذان وزرار الإيقاف يظهروا', 'So the adhan notification and stop button appear'), _adhanPermissions['notifications'] ?? false],
      <Object>['exactAlarm', t('المنبهات الدقيقة', 'Exact alarms'), t('عشان الأذان يأذن في وقته بالظبط مش متأخر', 'So the adhan calls exactly on time'), _adhanPermissions['exactAlarm'] ?? false],
      <Object>['fullScreen', t('شاشة العرض الكاملة', 'Full-screen display'), t('عشان مشهد الأذان ينور على الشاشة المقفولة', 'So the adhan scene lights the locked screen'), _adhanPermissions['fullScreen'] ?? false],
      <Object>['notificationDisplay', t('الإشعارات المنبثقة وشاشة القفل', 'Floating and lock-screen notifications'), t('فعّل «الإشعارات المنبثقة» وخلي عرض الإشعارات على شاشة القفل مفتوحًا، ثم ارجع هنا', 'Enable floating notifications and lock-screen display, then come back'), _adhanBool(state, 'notificationDisplayConfirmed', false)],
      <Object>['lockScreenDisplay', t('العرض على شاشة القفل', 'Show on lock screen'), t('من أذونات التطبيق فعّل «العرض على شاشة القفل» عشان مشهد الأذان يظهر فوق القفل، ثم ارجع هنا', 'In app permissions enable Show on lock screen so the adhan scene appears over the lock, then come back'), _adhanBool(state, 'lockScreenDisplayConfirmed', false)],
      <Object>['backgroundPopup', t('عرض النوافذ المنبثقة أثناء العمل في الخلفية', 'Display pop-up windows while running in the background'), t('من أذونات التطبيق فعّل «عرض النوافذ المنبثقة أثناء العمل في الخلفية» عشان شاشة الأذان تفتح لوحدها في وقتها، ثم ارجع هنا', 'In app permissions enable Display pop-up windows while running in the background so the adhan screen opens by itself on time, then come back'), _adhanBool(state, 'backgroundPopupConfirmed', false)],
      <Object>['battery', t('من غير قيود بطارية', 'No battery restrictions'), t('اختار «من غير قيود» عشان النظام ما يأجلش الأذان', 'Choose unrestricted so the system never delays the adhan'), _adhanPermissions['battery'] ?? false],
      <Object>['autostart', t('التشغيل التلقائي', 'Autostart'), t('فعّل التشغيل التلقائي لرفيق الدرب ثم ارجع هنا', 'Enable autostart for Rafiq Al Darb, then come back'), _adhanBool(state, 'autostartConfirmed', false)],
    ];
    if (steps.every((List<Object> s) => s[3] == true)) {
      return const SizedBox.shrink();
    }
    // تنبيه صغير هادي بيظهر بس لو إذن ناقص أو اتقفل،
    // والضغط عليه يفتح نفس خطوات الأذونات.
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gold.withAlpha(140)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          InkWell(
            onTap: () =>
                setState(() => _permissionsExpanded = !_permissionsExpanded),
            child: Row(children: <Widget>[
              Icon(Icons.info_outline_rounded, color: colors.onSecondaryContainer, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(t('في إذن ناقص عشان الأذان والتنبيهات توصل في وقتها', 'A permission is missing for the adhan and reminders to arrive on time'), style: TextStyle(color: colors.onSecondaryContainer, fontSize: 13.5, fontWeight: FontWeight.w700))),
              Icon(_permissionsExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: colors.onSecondaryContainer, size: 20),
            ]),
          ),
          if (_permissionsExpanded) const SizedBox(height: 10),
          if (_permissionsExpanded)
          for (final List<Object> step in steps)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: <Widget>[
                Icon(step[3] == true ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: step[3] == true ? colors.primary : colors.onSecondaryContainer, size: 22),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                  Text(step[1] as String, style: TextStyle(color: colors.onSecondaryContainer, fontSize: 14.5, height: 1.3, fontWeight: FontWeight.w800)),
                  Text(step[2] as String, style: TextStyle(color: colors.onSecondaryContainer, fontSize: 12.5, height: 1.35)),
                ])),
                if (step[3] != true)
                  FilledButton(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () async {
                      await AdhanScheduler.openPermissionSetting(step[0] as String);
                      if (step[0] == 'autostart') {
                        state.updateAdhanSetting('autostartConfirmed', true);
                      }
                      if (step[0] == 'notificationDisplay') {
                        state.updateAdhanSetting(
                          'notificationDisplayConfirmed',
                          true,
                        );
                      }
                      if (step[0] == 'lockScreenDisplay') {
                        state.updateAdhanSetting(
                          'lockScreenDisplayConfirmed',
                          true,
                        );
                      }
                      if (step[0] == 'backgroundPopup') {
                        state.updateAdhanSetting(
                          'backgroundPopupConfirmed',
                          true,
                        );
                      }
                      await _refreshAdhanPermissions();
                    },
                    child: Text(t('فعّل', 'Enable')),
                  ),
              ]),
            ),
        ],
      ),
    );
  }

  /// القيم الفعلية لإعدادات فرض من الخمسة، بالافتراضيات نفسها
  /// اللي الواجهة بتعرضها، عشان المقارنة والتطبيق يبقوا على
  /// اللي المستخدم شايفه فعلًا.
  Map<String, dynamic> _prayerSettingsSnapshot(AppState state, int index) {
    final Prayer prayer = Prayer.values[index];
    final String pk = 'p_${prayer.name}_';
    return <String, dynamic>{
      'manualEnabled': _adhanBool(state, '${pk}manualEnabled', false),
      'manualMinutes': _adhanInt(state, '${pk}manualMinutes', 0),
      'adjustment': state.prayerAdjustment(prayer),
      'enabled': _adhanBool(state, '${pk}enabled', true),
      'displayFullScreen': _adhanBool(state, '${pk}displayFullScreen', true),
      'theme': _adhanString(state, '${pk}theme', ''),
      'volume': _adhanDouble(state, '${pk}volume', 1.0),
      'reminderEnabled': _adhanBool(state, '${pk}reminderEnabled', true),
      'reminderMinutes': _adhanInt(state, '${pk}reminderMinutes', 16),
      'silent': _adhanBool(state, '${pk}silent', false),
      'muezzin': _adhanInt(
        state,
        '${pk}muezzin',
        AdhanVoices.indexOfId(_selectedVoice(state).id),
      ),
      'alertMode': _adhanInt(state, '${pk}alertMode', 0),
      'duaEnabled': _adhanBool(state, '${pk}duaEnabled', false),
      'iqamaEnabled': _adhanBool(state, '${pk}iqamaEnabled', true),
      'iqamaMinutes': _adhanInt(state, '${pk}iqamaMinutes', 16),
      'iqamaSound': _adhanInt(state, '${pk}iqamaSound', 0),
    };
  }

  void _beginAdvancedSnapshot() {
    final AppState state = AppScope.of(context);
    _advancedSnapshot =
        _prayerSettingsSnapshot(state, _selectedPrayer);
    _advancedSnapshotPrayer = _selectedPrayer;
  }

  bool get _advancedDirty {
    final Map<String, dynamic>? snapshot = _advancedSnapshot;
    if (!_advancedExpanded ||
        snapshot == null ||
        _advancedSnapshotPrayer != _selectedPrayer) {
      return false;
    }
    final Map<String, dynamic> current =
        _prayerSettingsSnapshot(AppScope.of(context), _selectedPrayer);
    for (final String key in snapshot.keys) {
      if (snapshot[key] != current[key]) {
        return true;
      }
    }
    return false;
  }

  /// تطبيق إعدادات الفرض الحالي على باقي الصلوات الخمس بس،
  /// من غير الشروق والضحى. صوت التذكير بيتنطق باسم كل فرض،
  /// فكل فرض ياخد صوت «اقتربت صلاة» بتاعه هو.
  void _applyAdvancedToOtherPrayers() {
    final AppState state = AppScope.of(context);
    final Map<String, dynamic> source =
        _prayerSettingsSnapshot(state, _selectedPrayer);
    final Map<String, dynamic> values = <String, dynamic>{};
    for (int i = 0; i < Prayer.values.length; i++) {
      if (i == _selectedPrayer) {
        continue;
      }
      final Prayer prayer = Prayer.values[i];
      final String pk = 'p_${prayer.name}_';
      for (final MapEntry<String, dynamic> entry in source.entries) {
        if (entry.key == 'adjustment') {
          continue;
        }
        values['$pk${entry.key}'] = entry.value;
      }
      values['${pk}reminderSound'] = i;
    }
    state.updateAdhanSettings(values);
    for (int i = 0; i < Prayer.values.length; i++) {
      if (i == _selectedPrayer) {
        continue;
      }
      state.setPrayerAdjustment(
        Prayer.values[i],
        source['adjustment'] as int,
      );
    }
  }

  /// عند الخروج من إعدادات فرض اتعدلت فعلًا: نسأل المستخدم
  /// يطبقها على باقي الصلوات الخمس ولا لا. «لا» تسيب كل فرض
  /// بإعداداته من غير ما تلغي اللي عمله في الفرض الحالي.
  Future<void> _confirmLeaveAdvancedPrayer() async {
    if (_applyPromptShowing || !_advancedDirty) {
      return;
    }
    _applyPromptShowing = true;
    final bool isArabic = AppStrings.of(context).isArabic;
    String t(String ar, String en) => isArabic ? ar : en;
    final bool? apply = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          content: Text(
            t(
              'هل تريد تطبيق هذه الإعدادات على باقي الصلوات الخمس؟',
              'Apply these settings to the other five prayers?',
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(t('لا', 'No')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(t('موافق', 'OK')),
            ),
          ],
        );
      },
    );
    _applyPromptShowing = false;
    if (!mounted) {
      return;
    }
    if (apply == true) {
      _applyAdvancedToOtherPrayers();
    }
    _beginAdvancedSnapshot();
  }

  /// صفحة الإعدادات العامة بتناديها قبل قفل مستطيل المكان،
  /// عشان الرسالة تظهر بأي طريقة خروج من إعدادات الفرض.
  Future<void> confirmLeaveAdvancedPrayer() =>
      _confirmLeaveAdvancedPrayer();

  Widget _prayerTab(BuildContext context, int index) {
    final bool isArabic = AppStrings.of(context).isArabic;
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Prayer prayer = Prayer.values[index];
    final bool selected = _selectedPrayer == index;

    return InkWell(
      onTap: () async {
        if (index == _selectedPrayer) {
          return;
        }
        await _confirmLeaveAdvancedPrayer();
        if (!mounted) {
          return;
        }
        setState(() => _selectedPrayer = index);
        _beginAdvancedSnapshot();
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(2, 10, 2, 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? colors.primary : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            isArabic ? prayer.nameAr : prayer.nameEn,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected
                  ? colors.primary
                  : colors.onSurfaceVariant,
              fontSize: 15,
              fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _advancedSection(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isArabic = strings.isArabic;
    final Prayer prayer = Prayer.values[_selectedPrayer];
    final String pk = 'p_${prayer.name}_';

    // صوت التذكير مخصص لكل فرض: «اقتربت صلاة الفرض» بس.
    final List<int> reminderIndexes = <int>[_selectedPrayer];
    final int savedReminder = _adhanInt(
      state,
      '${pk}reminderSound',
      _selectedPrayer,
    );
    final int reminderGlobal = reminderIndexes.contains(savedReminder)
        ? savedReminder
        : reminderIndexes.first;
    final int reminderLocal = reminderIndexes.indexOf(reminderGlobal);

    // اختيار الإقامة المحفوظ من القائمة القديمة: 7 كانت العفاسي
    // كاملة فتبقى هي، وأي اختيار تاني من اللي اتشالوا يرجع للحصري 1.
    final int savedIqama = _adhanInt(state, '${pk}iqamaSound', 0);
    final int iqamaIndex = savedIqama == 7 || savedIqama == 1 ? 1 : 0;

    String t(String ar, String en) => isArabic ? ar : en;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.gold.withAlpha(80)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _sectionHeader(
            context: context,
            title: t('إعدادات الصلاة المتقدمة', 'Advanced prayer settings'),
            icon: Icons.tune_rounded,
            expanded: _advancedExpanded,
            onTap: () async {
              if (_advancedExpanded) {
                await _confirmLeaveAdvancedPrayer();
                if (!mounted) {
                  return;
                }
                setState(() => _advancedExpanded = false);
              } else {
                setState(() => _advancedExpanded = true);
                _beginAdvancedSnapshot();
              }
            },
          ),
          if (_advancedExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      for (int i = 0; i < Prayer.values.length; i++) ...<Widget>[
                        if (i > 0) const SizedBox(width: 2),
                        Expanded(child: _prayerTab(context, i)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  _switchRow(
                    context: context,
                    label: t('تصحيح وقت الصلاة يدويًا', 'Manual prayer time correction'),
                    value: _adhanBool(state, '${pk}manualEnabled', false),
                    onChanged: (bool v) {
                      if (v) {
                        state.setPrayerAdjustment(
                          prayer,
                          _adhanInt(state, '${pk}manualMinutes', 0),
                        );
                      } else {
                        state.updateAdhanSetting(
                          '${pk}manualMinutes',
                          state.prayerAdjustment(prayer),
                        );
                        state.setPrayerAdjustment(prayer, 0);
                      }
                      state.updateAdhanSetting('${pk}manualEnabled', v);
                    },
                  ),
                  if (_adhanBool(state, '${pk}manualEnabled', false))
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            t('دقائق التصحيح', 'Correction minutes'),
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 14,
                              height: 1.3,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => state.setPrayerAdjustment(
                            prayer,
                            state.prayerAdjustment(prayer) - 1,
                          ),
                          icon: const Icon(Icons.remove_circle_outline_rounded),
                          color: colors.primary,
                        ),
                        SizedBox(
                          width: 70,
                          child: Text(
                            '${state.prayerAdjustment(prayer) > 0 ? '+' : ''}${state.prayerAdjustment(prayer)} ${strings.minutesShort}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton(
                          onPressed: () => state.setPrayerAdjustment(
                            prayer,
                            state.prayerAdjustment(prayer) + 1,
                          ),
                          icon: const Icon(Icons.add_circle_outline_rounded),
                          color: colors.primary,
                        ),
                      ],
                    ),
                  _switchRow(
                    context: context,
                    label: t('تفعيل الأذان في وقت الصلاة', 'Enable adhan at prayer time'),
                    value: _adhanBool(state, '${pk}enabled', true),
                    onChanged: (bool v) =>
                        state.updateAdhanSetting('${pk}enabled', v),
                  ),
                  _switchRow(
                    context: context,
                    label: t(
                      'شاشة العرض الكاملة وقت الأذان',
                      'Full-screen display at adhan time',
                    ),
                    value: _adhanBool(state, '${pk}displayFullScreen', true),
                    onChanged: (bool v) =>
                        state.updateAdhanSetting('${pk}displayFullScreen', v),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      _adhanBool(state, '${pk}displayFullScreen', true)
                          ? t(
                              'مفعّل: شاشة الأذان تظهر كاملة على الجهاز أثناء الأذان بإذنك.',
                              'On: the adhan screen shows full-screen during the adhan with your permission.',
                            )
                          : t(
                              'مقفول: صوت الأذان بس من غير شاشة، حتى لو فاتح أي تطبيق تاني.',
                              'Off: adhan sound only, no screen, even while using another app.',
                            ),
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ),
                  // مظهر أذان الفرض ده لوحده: يختاره من هنا ويتحفظ
                  // للفرض ده بس، ولو ما اختارش يبقى المظهر العام.
                  // الزراران في صف واحد تحت الصورة والنص عشان يبقوا
                  // جنب بعض على نفس الخط مهما اختلف ارتفاع العمودين.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Text(
                              '${t('مظهر أذان', 'Adhan theme for')} ${isArabic ? prayer.nameAr : prayer.nameEn}',
                              style: TextStyle(
                                color: colors.primary,
                                fontSize: 14.5,
                                height: 1.3,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${t('المظهر الحالي', 'Current theme')} (${isArabic ? _themeForPrayer(state, prayer).nameAr : _themeForPrayer(state, prayer).nameEn})',
                              style: TextStyle(
                                color: colors.onSurfaceVariant,
                                fontSize: 12.5,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: SizedBox(
                            height: 92,
                            child: _themeArt(
                              _themeForPrayer(state, prayer),
                              iconSize: 52,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (BuildContext routeContext) =>
                                    _AdhanThemesScreen(
                                      themes: _adhanThemes,
                                      artBuilder: _themeArt,
                                      settingKey: '${pk}theme',
                                      titleSuffixAr: prayer.nameAr,
                                      titleSuffixEn: prayer.nameEn,
                                      onPreview: (_AdhanTheme item) =>
                                          _openAdhanScene(context, item),
                                    ),
                              ),
                            );
                          },
                          child: Text(t('تغيير', 'Change')),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => _openAdhanScene(
                            context,
                            _themeForPrayer(state, prayer),
                          ),
                          child: Text(t('عرض', 'Preview')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _volumeRow(
                    context: context,
                    label: '${t('مستوى صوت أذان', 'Adhan volume for')} ${isArabic ? prayer.nameAr : prayer.nameEn}',
                    value: _adhanDouble(state, '${pk}volume', 1.0),
                    onChanged: (double v) =>
                        state.updateAdhanSetting('${pk}volume', v),
                    previewAsset: AdhanVoices
                        .all[_adhanInt(
                          state,
                          '${pk}muezzin',
                          AdhanVoices.indexOfId(_selectedVoice(state).id),
                        ).clamp(0, AdhanVoices.all.length - 1)]
                        .asset,
                  ),
                  _switchRow(
                    context: context,
                    label:
                        '${t('تذكير صوتي قبل الصلاة بـ', 'Voice reminder before prayer by')} ${_adhanInt(state, '${pk}reminderMinutes', 16)} ${t('دقيقة', 'minutes')}',
                    value: _adhanBool(state, '${pk}reminderEnabled', true),
                    onChanged: (bool v) =>
                        state.updateAdhanSetting('${pk}reminderEnabled', v),
                  ),
                  if (_adhanBool(state, '${pk}reminderEnabled', true)) ...<Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            t('مدة التذكير بالدقائق', 'Reminder minutes'),
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 14,
                              height: 1.3,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => state.updateAdhanSetting(
                            '${pk}reminderMinutes',
                            (_adhanInt(state, '${pk}reminderMinutes', 16) - 1)
                                .clamp(1, 120),
                          ),
                          icon: const Icon(Icons.remove_circle_outline_rounded),
                          color: colors.primary,
                        ),
                        SizedBox(
                          width: 56,
                          child: Text(
                            '${_adhanInt(state, '${pk}reminderMinutes', 16)}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton(
                          onPressed: () => state.updateAdhanSetting(
                            '${pk}reminderMinutes',
                            (_adhanInt(state, '${pk}reminderMinutes', 16) + 1)
                                .clamp(1, 120),
                          ),
                          icon: const Icon(Icons.add_circle_outline_rounded),
                          color: colors.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _choiceDropdown(
                      context: context,
                      label: t('صوت التنبيه قبل الأذان', 'Reminder sound before adhan'),
                      options: <List<String>>[
                        for (final int gi in reminderIndexes)
                          _reminderSounds[gi],
                      ],
                      selected: reminderLocal,
                      isArabic: isArabic,
                      onSelected: (int i) => state.updateAdhanSetting(
                        '${pk}reminderSound',
                        reminderIndexes[i],
                      ),
                      onPreview: (int i) {
                        unawaited(
                          _playPreview(
                            _reminderAssets[reminderIndexes[i]],
                            volume: _adhanDouble(state, '${pk}volume', 1.0),
                          ),
                        );
                      },
                      showPlayStop: true,
                      previewAsset: _reminderAssets[reminderGlobal],
                      previewVolume: _adhanDouble(state, '${pk}volume', 1.0),
                    ),
                    const SizedBox(height: 10),
                  ],
                  _switchRow(
                    context: context,
                    label: t('دخول وضع صامت أثناء وقت الصلاة', 'Silent mode during prayer'),
                    value: _adhanBool(state, '${pk}silent', false),
                    onChanged: (bool v) =>
                        state.updateAdhanSetting('${pk}silent', v),
                  ),
                  const SizedBox(height: 10),
                  _choiceDropdown(
                    context: context,
                    label:
                        '${t('مؤذن صلاة', 'Muezzin for')} ${isArabic ? prayer.nameAr : prayer.nameEn}',
                    options: _muezzins,
                    selected: _adhanInt(
                      state,
                      '${pk}muezzin',
                      AdhanVoices.indexOfId(_selectedVoice(state).id),
                    ),
                    isArabic: isArabic,
                    onSelected: (int i) =>
                        state.updateAdhanSetting('${pk}muezzin', i),
                    onPreview: (int i) => unawaited(
                      _playPreview(
                        AdhanVoices
                            .all[i.clamp(0, AdhanVoices.all.length - 1)]
                            .asset,
                        volume: _adhanDouble(state, '${pk}volume', 1.0),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _choiceDropdown(
                    context: context,
                    label: t('طريقة التنبيه في وقت الأذان', 'Alert mode at adhan time'),
                    options: const <List<String>>[
                      <String>['الأذان كامل', 'Full adhan'],
                      <String>['تكبير فقط', 'Takbir only'],
                      <String>[
                        'صوت إسلامي قصير من أصواتنا',
                        'Short Islamic sound from our voices',
                      ],
                    ],
                    selected: _adhanInt(state, '${pk}alertMode', 0),
                    isArabic: isArabic,
                    onSelected: (int i) =>
                        state.updateAdhanSetting('${pk}alertMode', i),
                    showPlayStop: true,
                    previewAsset: AdhanVoices
                        .all[_adhanInt(
                          state,
                          '${pk}muezzin',
                          AdhanVoices.indexOfId(_selectedVoice(state).id),
                        ).clamp(0, AdhanVoices.all.length - 1)]
                        .asset,
                    previewVolume: _adhanDouble(state, '${pk}volume', 1.0),
                  ),
                  const SizedBox(height: 18),
                  _settingsCard(
                    context: context,
                    title: t('إعدادات بعد الأذان', 'After adhan settings'),
                    children: <Widget>[
                      _switchRow(
                        context: context,
                        label: t(
                          'تفعيل الدعاء بعد الأذان',
                          'Enable dua after adhan',
                        ),
                        value: _adhanBool(state, '${pk}duaEnabled', false),
                        onChanged: (bool v) =>
                            state.updateAdhanSetting('${pk}duaEnabled', v),
                      ),
                      if (_adhanBool(state, '${pk}duaEnabled', false)) ...<Widget>[
                        const SizedBox(height: 6),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                t(
                                  'محمد متولي الشعراوي دعاء قصير',
                                  'Mohamed Metwally El Shaarawy short dua',
                                ),
                                style: TextStyle(
                                  color: colors.onSurface,
                                  fontSize: 14.5,
                                  height: 1.3,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            _playStopButton(
                              context: context,
                              asset: _duaAsset,
                              volume: _adhanDouble(state, '${pk}volume', 1.0),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          t(
                            'اللهم رب هذه الدعوة التامة…',
                            'Allahumma Rabba hadhihi ad-da\'wah at-tammah…',
                          ),
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  _settingsCard(
                    context: context,
                    title: t('إعدادات الإقامة', 'Iqama settings'),
                    children: <Widget>[
                      _switchRow(
                        context: context,
                        label: t(
                          'تفعيل تنبيه الإقامة',
                          'Enable iqama alert',
                        ),
                        value: _adhanBool(state, '${pk}iqamaEnabled', true),
                        onChanged: (bool v) =>
                            state.updateAdhanSetting('${pk}iqamaEnabled', v),
                      ),
                      if (_adhanBool(state, '${pk}iqamaEnabled', true)) ...<Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                t(
                                  'فرق الوقت بين الأذان والإقامة بالدقائق',
                                  'Minutes between adhan and iqama',
                                ),
                                style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 14,
                              height: 1.3,
                            ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => state.updateAdhanSetting(
                                '${pk}iqamaMinutes',
                                (_adhanInt(state, '${pk}iqamaMinutes', 16) - 1)
                                    .clamp(1, 120),
                              ),
                              icon: const Icon(
                                Icons.remove_circle_outline_rounded,
                              ),
                              color: colors.primary,
                            ),
                            SizedBox(
                              width: 56,
                              child: Text(
                                '${_adhanInt(state, '${pk}iqamaMinutes', 16)}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => state.updateAdhanSetting(
                                '${pk}iqamaMinutes',
                                (_adhanInt(state, '${pk}iqamaMinutes', 16) + 1)
                                    .clamp(1, 120),
                              ),
                              icon: const Icon(
                                Icons.add_circle_outline_rounded,
                              ),
                              color: colors.primary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        _choiceDropdown(
                          context: context,
                          label: t('صوت الإقامة', 'Iqama voice'),
                          options: _iqamaSounds,
                          selected: iqamaIndex,
                          isArabic: isArabic,
                          onSelected: (int i) =>
                              state.updateAdhanSetting('${pk}iqamaSound', i),
                          onPreview: (int i) {
                            unawaited(
                              _playPreview(
                                _iqamaAssets[i.clamp(
                                  0,
                                  _iqamaAssets.length - 1,
                                )],
                                volume:
                                    _adhanDouble(state, '${pk}volume', 1.0),
                              ),
                            );
                          },
                          showPlayStop: true,
                          previewAsset: _iqamaAssets[iqamaIndex],
                          previewVolume:
                              _adhanDouble(state, '${pk}volume', 1.0),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }


  @override
  String _formatPrayerTime(DateTime time, bool isArabic) {
    final int hour12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final String minute = time.minute.toString().padLeft(2, '0');
    final String suffix = isArabic
        ? (time.hour < 12 ? 'ص' : 'م')
        : (time.hour < 12 ? 'AM' : 'PM');
    return '$hour12:$minute $suffix';
  }

  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isArabic = strings.isArabic;
    final DateTime now = DateTime.now();
    final PrayerSchedule? schedule = state.schedule;

    /// الصلاة القادمة من الوقت الحالي. بعد العشاء بتبقى فجر بكرة،
    /// فالتمييز بيكون باسم الصلاة نفسها مش بمطابقة وقت النهاردة،
    /// وإلا ما فيش أي مستطيل هيتميز طول الليل.
    final PrayerEntry? nextEntry = state.nextPrayer(now);

    if (widget.embeddedSettings) {
      return PopScope(
        canPop: _allowAdvancedPop || !_advancedDirty,
        onPopInvokedWithResult: (bool didPop, dynamic result) async {
          if (didPop) {
            return;
          }
          await _confirmLeaveAdvancedPrayer();
          if (!mounted) {
            return;
          }
          setState(() => _allowAdvancedPop = true);
          Navigator.of(context).pop();
        },
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _adhanPermissionsCard(context),
          const SizedBox(height: 10),
          _placeAndMethodSection(context),
          const SizedBox(height: 10),
            _advancedSection(context),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(strings.prayerTimesTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 6),
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.location_on_rounded,
                      color: colors.primary,
                      size: 19,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.locationLabel(strings),
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (state.locationBusy)
                      const Padding(
                        padding: EdgeInsets.all(8),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        ),
                      )
                    else
                      IconButton.filledTonal(
                        onPressed: () => runLocationRefresh(context),
                        tooltip: strings.refreshLocation,
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.refresh_rounded, size: 20),
                      ),
                  ],
                ),
                Text(
                  DateFormatter.gregorian(now, arabic: isArabic),
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                if (state.hasLocation)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => showManualLocationDialog(context),
                    icon: const Icon(Icons.edit_rounded, size: 15),
                    label: Text(strings.manualLocationName),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (schedule != null)
            for (final PrayerEntry entry in schedule.today) ...<Widget>[
              _PrayerTimeRow(
                name: isArabic ? entry.prayer.nameAr : entry.prayer.nameEn,
                // الصلاة القادمة تعرض وقتها الفعلي (فجر بكرة بعد العشاء)،
                // زي بطاقات الصفحة الرئيسية بالظبط.
                time: _formatPrayerTime(
                  nextEntry?.prayer == entry.prayer
                      ? nextEntry!.time
                      : entry.time,
                  isArabic,
                ),
                highlighted: nextEntry?.prayer == entry.prayer,
                isNextLabel: isArabic ? 'الصلاة القادمة' : 'Next prayer',
              ),
              const SizedBox(height: 8),
            ],
          if (schedule == null)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: colors.surfaceContainer,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Column(
                children: <Widget>[
                  Icon(
                    Icons.schedule_rounded,
                    color: colors.primary,
                    size: 32,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    strings.prayerTimesNotAvailable,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 14.5,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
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
        ],
      ),
    );
  }
}

class _PrayerTimeRow extends StatelessWidget {
  const _PrayerTimeRow({
    required this.name,
    required this.time,
    required this.highlighted,
    required this.isNextLabel,
  });

  final String name;
  final String time;
  final bool highlighted;
  final String isNextLabel;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    // الصلاة القادمة مستطيلها كريمي مميز زي بطاقة الصلاة القادمة
    // في الصفحة الرئيسية، مش مجرد إطار رفيع على نفس الخلفية.
    final Color rowBackground = highlighted
        ? (isDark ? const Color(0xFFC8B383) : const Color(0xFFF7F0E2))
        : colors.surfaceContainer;
    final Color rowText = highlighted
        ? (isDark ? const Color(0xFF000000) : const Color(0xFF132A24))
        : colors.onSurface;
    final Color rowAccent = highlighted
        ? (isDark ? const Color(0xFF6E5320) : const Color(0xFF0D5C46))
        : colors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: rowBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlighted ? rowAccent : colors.outlineVariant,
          width: highlighted ? 2 : 1,
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.schedule_rounded,
            color: highlighted ? rowAccent : colors.onSurfaceVariant,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: <Widget>[
                Text(
                  name,
                  style: TextStyle(
                    color: rowText,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (highlighted) ...<Widget>[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: rowAccent,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      isNextLabel,
                      style: TextStyle(
                        color: rowBackground,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Text(
            time,
            style: TextStyle(
              color: rowText,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdhanTheme {
  const _AdhanTheme(this.id, this.nameAr, this.nameEn, this.asset);

  final String id;
  final String nameAr;
  final String nameEn;
  final String asset;
}

class _AdhanThemesScreen extends StatefulWidget {
  const _AdhanThemesScreen({
    required this.themes,
    required this.artBuilder,
    required this.onPreview,
    this.settingKey = 'theme',
    this.titleSuffixAr,
    this.titleSuffixEn,
  });

  final List<_AdhanTheme> themes;
  final Widget Function(_AdhanTheme theme, {double iconSize}) artBuilder;
  final ValueChanged<_AdhanTheme> onPreview;

  /// مفتاح الحفظ: 'theme' للمظهر العام، أو p_<prayer>_theme
  /// لمظهر فرض بعينه من إعداداته المتقدمة.
  final String settingKey;
  final String? titleSuffixAr;
  final String? titleSuffixEn;

  @override
  State<_AdhanThemesScreen> createState() => _AdhanThemesScreenState();
}

class _AdhanThemesScreenState extends State<_AdhanThemesScreen> {
  String? _downloadingId;
  double _downloadProgress = 0;

  Future<void> _download(AppState state, _AdhanTheme theme) async {
    if (_downloadingId != null) {
      return;
    }
    setState(() {
      _downloadingId = theme.id;
      _downloadProgress = 0;
    });
    for (int step = 1; step <= 12; step++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      if (!mounted) {
        return;
      }
      setState(() => _downloadProgress = step / 12);
    }
    final dynamic raw = state.adhanSettings['downloadedThemes'];
    final Set<String> downloaded = <String>{'default', theme.id};
    if (raw is List) {
      for (final dynamic item in raw) {
        if (item is String) {
          downloaded.add(item);
        }
      }
    }
    state.updateAdhanSetting('downloadedThemes', downloaded.toList());
    if (!mounted) {
      return;
    }
    setState(() {
      _downloadingId = null;
      _downloadProgress = 0;
    });
  }

  /// اختيار المظهر: لو لسه ما اتحمّلش يتحمّل الأول وبعدين
  /// يتختار ويتحفظ، وعلامة الصح تنتقل له على طول.
  Future<void> _selectTheme(
    AppState state,
    _AdhanTheme theme,
    bool isDownloaded,
  ) async {
    if (!isDownloaded) {
      await _download(state, theme);
      if (!mounted) {
        return;
      }
    }
    state.updateAdhanSetting(widget.settingKey, theme.id);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isArabic = strings.isArabic;
    // المختار هو المحفوظ في مفتاح الشاشة دي، ولو الفرض ما اختارش
    // لسه يبان المظهر العام هو المختار لأنه الافتراضي بتاعه.
    final dynamic savedForKey = state.adhanSettings[widget.settingKey];
    final dynamic savedGeneral = state.adhanSettings['theme'];
    final String selectedId = savedForKey is String && savedForKey.isNotEmpty
        ? savedForKey
        : (savedGeneral is String && savedGeneral.isNotEmpty
              ? savedGeneral
              : 'default');
    final Set<String> downloaded = <String>{'default'};
    final dynamic raw = state.adhanSettings['downloadedThemes'];
    if (raw is List) {
      for (final dynamic item in raw) {
        if (item is String) {
          downloaded.add(item);
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isArabic
              ? 'مظاهر الأذان${widget.titleSuffixAr == null ? '' : ' — ${widget.titleSuffixAr}'}'
              : 'Adhan themes${widget.titleSuffixEn == null ? '' : ' — ${widget.titleSuffixEn}'}',
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        itemCount: widget.themes.length,
        itemBuilder: (BuildContext context, int index) {
          final _AdhanTheme theme = widget.themes[index];
          final bool selected = theme.id == selectedId;
          final bool isDownloaded = downloaded.contains(theme.id);
          final bool downloading = _downloadingId == theme.id;
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? colors.primary : colors.outlineVariant,
                width: selected ? 1.8 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Container(
                  color: colors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: <Widget>[
                      IconButton(
                        onPressed: downloading
                            ? null
                            : () => _selectTheme(state, theme, isDownloaded),
                        icon: Icon(
                          selected
                              ? Icons.check_box_rounded
                              : Icons.check_box_outline_blank_rounded,
                          color: colors.onPrimary,
                          size: 26,
                        ),
                        tooltip: isArabic ? 'اختيار المظهر' : 'Select theme',
                      ),
                      Expanded(
                        child: Text(
                          isArabic ? theme.nameAr : theme.nameEn,
                          style: TextStyle(
                            color: colors.onPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      FilledButton.tonal(
                        onPressed: downloading
                            ? null
                            : () {
                                if (isDownloaded) {
                                  state.updateAdhanSetting(
                                    widget.settingKey,
                                    theme.id,
                                  );
                                  widget.onPreview(theme);
                                } else {
                                  _selectTheme(state, theme, isDownloaded);
                                }
                              },
                        child: Text(
                          isDownloaded
                              ? (isArabic ? 'عرض' : 'Preview')
                              : (isArabic ? 'تحميل' : 'Download'),
                        ),
                      ),
                    ],
                  ),
                ),
                if (downloading)
                  LinearProgressIndicator(
                    value: 1 - _downloadProgress,
                    minHeight: 3,
                    backgroundColor: Colors.white,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Color.lerp(
                        const Color(0xFFF2C14E),
                        Colors.white,
                        _downloadProgress,
                      )!,
                    ),
                  ),
                InkWell(
                  onTap: downloading
                      ? null
                      : () => _selectTheme(state, theme, isDownloaded),
                  child: SizedBox(
                    height: 150,
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        widget.artBuilder(theme, iconSize: 76),
                        Positioned(
                          top: 6,
                          left: 6,
                          child: IconButton(
                            onPressed: () {
                              showDialog<void>(
                                context: context,
                                builder: (BuildContext dialogContext) {
                                  return Dialog(
                                    insetPadding: const EdgeInsets.all(16),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(18),
                                      child: SizedBox(
                                        height: 420,
                                        child: widget.artBuilder(
                                          theme,
                                          iconSize: 130,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                            icon: const Icon(
                              Icons.zoom_in_rounded,
                              color: Colors.white,
                            ),
                            tooltip:
                                isArabic ? 'تكبير الصورة' : 'Enlarge image',
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            color: Colors.black.withAlpha(110),
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Text(
                              selected
                                  ? (isArabic
                                        ? 'المظهر المختار'
                                        : 'Selected theme')
                                  : (isArabic
                                        ? 'انقر على الصورة لاختيار المظهر'
                                        : 'Tap image to select theme'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// مشهد الأذان: يعرض المظهر الحالي ويشغّل الأذان كاملًا بصوت المؤذن
/// المختار، من غير عداد، مع إيقاف وإغلاق.
class _AdhanSceneScreen extends StatefulWidget {
  const _AdhanSceneScreen({
    required this.theme,
    required this.art,
    required this.voice,
    required this.volume,
  });

  final _AdhanTheme theme;
  final Widget art;
  final AdhanVoice voice;
  final double volume;

  @override
  State<_AdhanSceneScreen> createState() => _AdhanSceneScreenState();
}

class _AdhanSceneScreenState extends State<_AdhanSceneScreen>
    with SingleTickerProviderStateMixin {
  final AudioPlayer _player = AudioPlayer();
  bool _playing = false;
  bool _failed = false;
  Duration? _duration;
  StreamSubscription<Duration?>? _durationSub;

  // حركة واضحة محسوسة على الصورة الحقيقية (تكبير وانزلاق) طول الأذان،
  // بدل الفيديو اللي محتاج حزمة تشغيل فيديو جديدة.
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  )..repeat(reverse: true);

  /// جمل الأذان بالترتيب كما يقولها المؤذن، وللفجر «الصلاة خير من النوم»
  /// في مكانها بعد «حي على الفلاح».
  // التكبيرتان كل واحدة في سطر لوحدها، مش لازقين في بعض.
  List<String> get _phrasesAr => <String>[
        'الله أكبر\nالله أكبر',
        'الله أكبر\nالله أكبر',
        'أشهد أن لا إله إلا الله',
        'أشهد أن لا إله إلا الله',
        'أشهد أن محمدًا رسول الله',
        'أشهد أن محمدًا رسول الله',
        'حي على الصلاة',
        'حي على الصلاة',
        'حي على الفلاح',
        'حي على الفلاح',
        if (widget.voice.isFajr) ...<String>[
          'الصلاة خير من النوم',
          'الصلاة خير من النوم',
        ],
        'الله أكبر\nالله أكبر',
        'لا إله إلا الله',
      ];

  List<String> get _phrasesEn => <String>[
        'Allahu Akbar\nAllahu Akbar',
        'Allahu Akbar\nAllahu Akbar',
        'Ashhadu an la ilaha illa Allah',
        'Ashhadu an la ilaha illa Allah',
        'Ashhadu anna Muhammadan Rasul Allah',
        'Ashhadu anna Muhammadan Rasul Allah',
        'Hayya ala as-salah',
        'Hayya ala as-salah',
        'Hayya ala al-falah',
        'Hayya ala al-falah',
        if (widget.voice.isFajr) ...<String>[
          'As-salatu khayrun min an-nawm',
          'As-salatu khayrun min an-nawm',
        ],
        'Allahu Akbar\nAllahu Akbar',
        'La ilaha illa Allah',
      ];

  /// أوزان نسبية لمدة كل جملة، والتزامن بنسبة موضع التشغيل من مدة
  /// ملف المؤذن المختار فعليًا.
  List<double> get _phraseWeights => <double>[
        1, 1, 1.35, 1.35, 1.35, 1.35, 1.1, 1.1, 1.1, 1.1,
        if (widget.voice.isFajr) ...<double>[1.25, 1.25],
        1, 1.3,
      ];

  int _phraseIndexAt(double fraction) {
    final List<double> weights = _phraseWeights;
    final double total =
        weights.fold<double>(0, (double a, double b) => a + b);
    double acc = 0;
    for (int i = 0; i < weights.length; i++) {
      acc += weights[i] / total;
      if (fraction < acc) {
        return i;
      }
    }
    return weights.length - 1;
  }

  @override
  void initState() {
    super.initState();
    _durationSub = _player.durationStream.listen((Duration? d) {
      if (d != null && mounted) {
        setState(() => _duration = d);
      }
    });
    _start();
  }

  Future<void> _start() async {
    try {
      _duration = await _player.setAsset(widget.voice.asset);
      await _player.setVolume(widget.volume.clamp(0.0, 1.0));
      if (!mounted) {
        return;
      }
      setState(() => _playing = true);
      // play() لا يكتمل إلا بانتهاء الأذان، فلا ننتظره هنا.
      unawaited(
        _player.play().then((_) {
          if (mounted) {
            setState(() => _playing = false);
          }
        }),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _playing = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _stopAndClose() async {
    await _player.stop();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _durationSub?.cancel();
    _motion.dispose();
    _player.dispose();
    super.dispose();
  }

  /// ظلال ناعمة متعددة الطبقات حوالين الكلام عشان يقرأ بوضوح فوق
  /// الصورة من غير أي برواز أو خلفية وراه.
  static const List<Shadow> _softShadows = <Shadow>[
    Shadow(color: Color(0xCC000000), blurRadius: 18, offset: Offset(0, 3)),
    Shadow(color: Color(0x99000000), blurRadius: 42, offset: Offset(0, 6)),
    Shadow(color: Color(0x66D9B45B), blurRadius: 30),
  ];

  /// زخرفة ذهبية خفيفة: خطين وبينهم معيّن صغير، فوق الجملة وتحتها
  /// بدل البرواز.
  Widget _ornament() {
    const Color gold = Color(0xFFD9B45B);
    Widget line() => Container(
          width: 46,
          height: 1.2,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: <Color>[gold.withAlpha(0), gold.withAlpha(200)],
            ),
          ),
        );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        line(),
        const SizedBox(width: 10),
        Transform.rotate(
          angle: 0.7853981633974483,
          child: Container(width: 7, height: 7, color: gold),
        ),
        const SizedBox(width: 10),
        Transform.scale(scaleX: -1, child: line()),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final bool isArabic = strings.isArabic;
    final PrayerEntry? next = state.schedule?.nextAfter(DateTime.now());

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          AnimatedBuilder(
            animation: _motion,
            builder: (BuildContext context, Widget? child) {
              final double t = Curves.easeInOut.transform(_motion.value);
              // حركة واضحة محسوسة فعلًا: تكبير كبير وانزلاق واسع
              // رايح جاي طول الأذان، مش صورة ثابتة.
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..translate(-58 + (116 * t), -30 + (60 * t))
                  ..scale(1.18 + (0.30 * t), 1.18 + (0.30 * t)),
                child: child,
              );
            },
            child: widget.art,
          ),
          // تدرّج خفيف على الأطراف بس (فوق وتحت) عشان الصورة تفضل
          // صافية في النص حوالين الجملة من غير برواز.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Colors.black.withAlpha(95),
                  Colors.transparent,
                  Colors.transparent,
                  Colors.black.withAlpha(125),
                ],
                stops: const <double>[0, 0.32, 0.62, 1],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: <Widget>[
                Align(
                  alignment: AlignmentDirectional.topEnd,
                  child: IconButton(
                    onPressed: _stopAndClose,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withAlpha(70),
                    ),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    tooltip: strings.close,
                  ),
                ),
                const Spacer(),
                // كلمات الأذان جملة جملة، متزامنة مع موضع تشغيل
                // صوت المؤذن: الجملة تظهر مع صوتها وتتشال وتتحط
                // اللي بعدها مع صوتها لحد «لا إله إلا الله».
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: StreamBuilder<Duration>(
                    stream: _player.positionStream,
                    builder:
                        (BuildContext context,
                            AsyncSnapshot<Duration> snapshot) {
                          final Duration pos =
                              snapshot.data ?? Duration.zero;
                          final Duration? dur = _duration ?? _player.duration;
                          final double fraction =
                              (dur == null || dur.inMilliseconds == 0)
                              ? 0
                              : (pos.inMilliseconds / dur.inMilliseconds)
                                    .clamp(0.0, 1.0);
                          final List<String> phrases = isArabic
                              ? _phrasesAr
                              : _phrasesEn;
                          final int index = _phraseIndexAt(fraction);
                          return Column(
                            children: <Widget>[
                              // الجملة من غير برواز خالص: كلام كبير أبيض
                              // دافئ بظلال ناعمة فوق الصورة على طول،
                              // وزخرفة ذهبية خفيفة فوقه وتحته، وبيتبدل
                              // مع الصوت بتلاشي وانزلاق هادي.
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 750),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                transitionBuilder:
                                    (Widget child, Animation<double> anim) {
                                      return FadeTransition(
                                        opacity: anim,
                                        child: SlideTransition(
                                          position: Tween<Offset>(
                                            begin: const Offset(0, 0.10),
                                            end: Offset.zero,
                                          ).animate(anim),
                                          child: ScaleTransition(
                                            scale: Tween<double>(
                                              begin: 0.97,
                                              end: 1,
                                            ).animate(anim),
                                            child: child,
                                          ),
                                        ),
                                      );
                                    },
                                child: Column(
                                  key: ValueKey<int>(index),
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    _ornament(),
                                    const SizedBox(height: 20),
                                    Text(
                                      phrases[index],
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Color(0xFFFFF6E0),
                                        fontSize: 46,
                                        height: 1.65,
                                        fontWeight: FontWeight.w800,
                                        shadows: _softShadows,
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    _ornament(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 22),
                              // نقاط تقدم رفيعة وأنيقة، والحالية بتتمدد
                              // بالذهبي بحركة ناعمة.
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  for (int i = 0; i < phrases.length; i++)
                                    AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 450,
                                      ),
                                      curve: Curves.easeOutCubic,
                                      width: i == index ? 26 : 5,
                                      height: 5,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: i == index
                                            ? const Color(0xFFD9B45B)
                                            : Colors.white.withAlpha(85),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          );
                        },
                  ),
                ),
                const SizedBox(height: 26),
                // اسم الصلاة والمؤذن بس، بشكل صغير أنيق من غير وقت
                // يزحم المشهد.
                if (next != null)
                  Text(
                    isArabic
                        ? 'أذان ${next.prayer.nameAr}'
                        : '${next.prayer.nameEn} Adhan',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFE8CE8F),
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      shadows: _softShadows,
                    ),
                  ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.mic_none_rounded,
                      size: 16,
                      color: Colors.white.withAlpha(190),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isArabic ? widget.voice.nameAr : widget.voice.nameEn,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withAlpha(215),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        shadows: _softShadows,
                      ),
                    ),
                  ],
                ),
                if (_failed) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    isArabic
                        ? 'تعذر تشغيل صوت الأذان الآن'
                        : 'Could not play the adhan voice now',
                    style: const TextStyle(color: Colors.white, fontSize: 15),
                  ),
                ],
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: _stopAndClose,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white.withAlpha(238),
                    foregroundColor: const Color(0xFF222222),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 30,
                      vertical: 14,
                    ),
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  icon: Icon(
                    _playing ? Icons.stop_rounded : Icons.close_rounded,
                  ),
                  label: Text(
                    _playing
                        ? (isArabic ? 'إيقاف' : 'Stop')
                        : strings.close,
                  ),
                ),
                const Spacer(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
