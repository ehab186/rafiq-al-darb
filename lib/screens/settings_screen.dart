import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart' show MethodChannel, rootBundle;
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../app.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import 'about_screen.dart';
import 'prayer_times_screen.dart';
import 'profile_screen.dart';

/// الإعدادات العامة: مستطيلات بسهم وقائمة منسدلة بنفس فكرة
/// مواقيت الصلاة، وكل اختيار يتحفظ ويتطبق فعليًا.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.openSection});

  /// رقم مستطيل يُفتح عند الدخول بأمر صوتي (1 مكان وحساب، 2 سمات،
  /// 3 جمعة وصلاة على النبي، 4 ودجت وإشعارات، 5 شروق وضحى وقيام،
  /// 6 أذكار، 7 حول البرنامج).
  final int? openSection;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final Set<int> _open = <int>{
    if (widget.openSection != null) widget.openSection!,
  };

  /// مفتاح إعدادات الصلاة المدمجة، عشان قبل قفل مستطيل المكان
  /// نسأل المستخدم عن تطبيق إعدادات الفرض على باقي الصلوات.
  final GlobalKey<PrayerTimesScreenState> _prayerSettingsKey =
      GlobalKey<PrayerTimesScreenState>();

  /// أصوات الصلاة على النبي المرخصة الموثقة
  /// (assets/salawat/SALAWAT_SOURCE.md)، والاختيار محفوظ
  /// في salawatSound ويتجدول التنبيه بيه.
  static const List<String> _salawatAssets = <String>[
    'assets/salawat/salli_ala_muhammad.mp3',
    'assets/salawat/la_tansa_zikrallah.mp3',
    'assets/salawat/salawat_madinah_child.mp3',
    'assets/salawat/salawat_ibrahimiyya_jumah_short.mp3',
    'assets/salawat/salawat_azwaj_jumah.mp3',
  ];

  final AudioPlayer _previewPlayer = AudioPlayer();
  bool _previewPlaying = false;
  String? _previewAsset;
  int _previewGeneration = 0;

  @override
  void dispose() {
    _previewPlayer.dispose();
    super.dispose();
  }

  /// تشغيل معاينة صوت الصلاة على النبي من الأول، ويدوس تاني يقف.
  Future<void> _playPreview(String asset) async {
    final int generation = ++_previewGeneration;
    // أي صوت مجدول شغال يقف الأول عشان ما يتداخلش مع المعاينة.
    unawaited(_stopScheduledPlayback());
    try {
      await _previewPlayer.stop();
      try {
        await _previewPlayer.setAsset(asset);
      } catch (_) {
        // الأصل جديد بعد آخر تثبيت كامل: يتشغل من نسخة ملف
        // مؤقتة مقروءة من حزمة الأصول الحالية.
        final data = await rootBundle.load(asset);
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        final Directory tempDir = await getTemporaryDirectory();
        final File file = File(
          '${tempDir.path}/preview_${bytes.length}_${asset.replaceAll('/', '_')}',
        );
        if (!await file.exists() || await file.length() != bytes.length) {
          await file.writeAsBytes(bytes, flush: true);
        }
        await _previewPlayer.stop();
        await _previewPlayer.setFilePath(file.path);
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
    } catch (_) {
      if (generation != _previewGeneration) {
        return;
      }
      if (mounted) {
        setState(() => _previewPlaying = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'تعذر تشغيل الصوت، أعد تشغيل التطبيق بالكامل وحاول تاني',
            ),
          ),
        );
      }
    }
  }

  /// إيقاف صوت تنبيه مجدول شغال أصلًا (الصلاة على النبي اللي
  /// اشتغلت لوحدها في معادها): زرار الإيقاف هنا يوقفها هي كمان،
  /// مش المعاينة بس، فما تفضلش شغالة بعد قفل البرنامج.
  Future<void> _stopScheduledPlayback() async {
    try {
      await const MethodChannel('rafiq_al_darb/adhan_alarm')
          .invokeMethod<void>('stopScheduledPlayback');
    } catch (_) {}
  }

  Future<void> _stopPreview() async {
    _previewGeneration++;
    unawaited(_stopScheduledPlayback());
    try {
      await _previewPlayer.stop();
    } catch (_) {}
    if (mounted) {
      setState(() => _previewPlaying = false);
    }
  }

  /// زرار تشغيل/إيقاف واضح جنب اختيار الصوت.
  Widget _playStopButton(BuildContext context, String asset) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool playing = _previewPlaying && _previewAsset == asset;
    return IconButton.filled(
      onPressed: () {
        if (playing) {
          unawaited(_stopPreview());
        } else {
          unawaited(_playPreview(asset));
        }
      },
      tooltip: playing ? 'إيقاف' : 'استماع',
      style: IconButton.styleFrom(
        backgroundColor: playing ? colors.error : colors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(40, 40),
        maximumSize: const Size(40, 40),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
      icon: Icon(
        playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
        size: 21,
      ),
    );
  }

  bool _bool(AppState state, String key, bool fallback) {
    final dynamic v = state.adhanSettings[key];
    return v is bool ? v : fallback;
  }

  int _int(AppState state, String key, int fallback) {
    final dynamic v = state.adhanSettings[key];
    return v is num ? v.toInt() : fallback;
  }

  String _t(AppState state, String ar, String en) =>
      state.locale.languageCode == 'ar' ? ar : en;

  String _formatMinutes(int minutes, bool isArabic) {
    final int h24 = (minutes ~/ 60) % 24;
    final int m = minutes % 60;
    final int h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    final String mm = m.toString().padLeft(2, '0');
    final String suffix = isArabic
        ? (h24 < 12 ? 'ص' : 'م')
        : (h24 < 12 ? 'AM' : 'PM');
    return '${h12.toString().padLeft(2, '0')}:$mm $suffix';
  }

  /// ساعة دائرية بأرقامها وعقرب آخره دايرة، وفوق الوقت وص/م
  /// للتبديل، و«موافق»/«إلغاء» — منتقي وقت النظام الدائري.
  Future<void> _pickTime(
    BuildContext context,
    AppState state,
    String key,
    int currentMinutes,
  ) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: (currentMinutes ~/ 60) % 24,
        minute: currentMinutes % 60,
      ),
      initialEntryMode: TimePickerEntryMode.dial,
      helpText: _t(state, 'اختر الوقت', 'Choose time'),
      cancelText: _t(state, 'إلغاء', 'Cancel'),
      confirmText: _t(state, 'موافق', 'OK'),
    );
    if (picked != null) {
      state.updateAdhanSetting(key, picked.hour * 60 + picked.minute);
    }
  }

  Widget _section(
    BuildContext context, {
    required int index,
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool open = _open.contains(index);
    // ألوان بطاقات صفحة الأذكار بالظبط: الداكن زمردي، والفاتح أزرق
    // العد التنازلي، بإطار ذهبي ونص كريمي وأيقونة ذهبية.
    final bool dark = theme.brightness == Brightness.dark;
    final Color cardColor =
        dark ? AppColors.emerald : AppColors.lightCountdownSurface;
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.gold.withAlpha(120)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          InkWell(
            onTap: () async {
              if (open && index == 1) {
                await _prayerSettingsKey.currentState
                    ?.confirmLeaveAdvancedPrayer();
                if (!mounted) {
                  return;
                }
              }
              setState(() {
                if (open) {
                  _open.remove(index);
                } else {
                  _open.add(index);
                }
              });
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                children: <Widget>[
                  Icon(icon, color: AppColors.gold, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.cream,
                        fontSize: 15.5,
                        height: 1.3,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Icon(
                    open
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.keyboard_arrow_left_rounded,
                    color: AppColors.cream,
                  ),
                ],
              ),
            ),
          ),
          if (open) ...<Widget>[
            Divider(height: 1, color: AppColors.gold.withAlpha(120)),
            // المستطيل نفسه بلون بطاقات الأذكار، لكن القائمة المنسدلة
            // من جوه بألوانها الأصلية قبل تغيير الألوان: خلفية الصفحة
            // الأصلية ونصها الواضح، مش لون الزرار.
            Container(
              color: colors.surface,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _switchRow(
    BuildContext context,
    AppState state, {
    required String label,
    required String key,
    required bool fallback,
  }) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool value = _bool(state, key, fallback);
    final bool isArabic = state.locale.languageCode == 'ar';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 14,
                height: 1.3,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: value ? colors.primary : colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              value
                  ? (isArabic ? 'مفعّل' : 'On')
                  : (isArabic ? 'مقفول' : 'Off'),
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
            onChanged: (bool v) => state.updateAdhanSetting(key, v),
          ),
        ],
      ),
    );
  }

  Widget _dropdownRow(
    BuildContext context,
    AppState state, {
    required String label,
    required List<String> options,
    required int selected,
    required ValueChanged<int> onChanged,
    String? previewAsset,
  }) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final int safe = selected.clamp(0, options.length - 1);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 14.5,
              height: 1.3,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              Expanded(
                child: PopupMenuButton<int>(
            initialValue: safe,
            onSelected: onChanged,
            itemBuilder: (BuildContext context) => <PopupMenuEntry<int>>[
              for (int i = 0; i < options.length; i++) ...<PopupMenuEntry<int>>[
                PopupMenuItem<int>(value: i, child: Text(options[i])),
                if (i < options.length - 1) const PopupMenuDivider(),
              ],
            ],
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.arrow_drop_down_rounded,
                    color: colors.onSurfaceVariant,
                    size: 20,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      options[safe],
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
            ),
                ),
              ),
              if (previewAsset != null) ...<Widget>[
                const SizedBox(width: 8),
                _playStopButton(context, previewAsset),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _radioRow(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: <Widget>[
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected ? colors.primary : colors.onSurfaceVariant,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 14.5,
                  height: 1.3,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _checkTimeRow(
    BuildContext context,
    AppState state, {
    required String label,
    required String enabledKey,
    required String minutesKey,
    required int defaultMinutes,
  }) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isArabic = state.locale.languageCode == 'ar';
    final bool enabled = _bool(state, enabledKey, true);
    final int minutes = _int(state, minutesKey, defaultMinutes);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          Checkbox(
            value: enabled,
            onChanged: (bool? v) =>
                state.updateAdhanSetting(enabledKey, v ?? false),
          ),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 14.5,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => _pickTime(context, state, minutesKey, minutes),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Text(
                _formatMinutes(minutes, isArabic),
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmResetSettings(BuildContext context) async {
    final AppState state = AppScope.of(context);
    final bool isArabic = state.locale.languageCode == 'ar';
    String t(String ar, String en) => isArabic ? ar : en;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final ColorScheme colors = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: Text(
            t(
              'إعادة ضبط الإعدادات للافتراضية؟',
              'Reset settings to defaults?',
            ),
          ),
          content: SingleChildScrollView(
            child: Text(
              t(
                'اللي هيرجع للوضع الافتراضي:\n'
                '• اللغة والمظهر (الداكنة هي الافتراضية)\n'
                '• إعدادات قراءة المصحف: حجم الخط وطريقة القراءة والسرعة ولون الصفحة\n'
                '• طريقة حساب المواقيت والمذهب والتصحيحات اليدوية والنطاق الزمني والتوقيت الصيفي\n'
                '• كل إعدادات الأذان والإشعارات: المؤذن والمظاهر والأصوات والتذكير والدعاء والإقامة والصلاة على النبي والشروق والضحى وقيام الليل والأذكار\n'
                '• القارئ الافتراضي للتلاوات وإعدادات عرض الأذكار\n'
                '• معالج إعداد أول مرة هيرجع يظهر من الأول\n\n'
                'اللي مش هيتأثر خالص:\n'
                '• اسمك وصورتك\n'
                '• العلامات المرجعية وآخر صفحة وصلت لها\n'
                '• التظليل والملاحظات على الآيات\n'
                '• مفضلة الأذكار وتقدمك فيها\n'
                '• موقعك المحفوظ والتلاوات اللي نزلتها',
                'What returns to defaults:\n'
                '• Language and appearance (dark is the default)\n'
                '• Mushaf reading: font size, reading mode, speed, page color\n'
                '• Calculation method, madhab, manual corrections, time zone and DST\n'
                '• All adhan and notification settings\n'
                '• Default reciter and adhkar display settings\n'
                '• The first-run setup wizard will show again\n\n'
                'What will not be affected at all:\n'
                '• Your name and photo\n'
                '• Bookmarks and your last page\n'
                '• Ayah highlights and notes\n'
                '• Adhkar favorites and progress\n'
                '• Your saved location and downloaded recitations',
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(t('إلغاء', 'Cancel')),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colors.error,
                foregroundColor: colors.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(t('أيوه، رجّع الافتراضية', 'Yes, reset to defaults')),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    await state.resetSettingsToDefaults();
    if (context.mounted) {
      Navigator.of(context).popUntil((Route<dynamic> r) => r.isFirst);
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t(
              'رجعت الإعدادات للوضع الافتراضي',
              'Settings are back to defaults',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isArabic = state.locale.languageCode == 'ar';
    String t(String ar, String en) => isArabic ? ar : en;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          t('الإعدادات العامة', 'General settings'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: colors.outlineVariant.withAlpha(90)),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: <Widget>[
          // الملف الشخصي يفضل زي ما هو.
          Container(
            decoration: BoxDecoration(
              // نفس لون بطاقات الأذكار: زمردي داكنًا وأزرق فاتحًا.
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.emerald
                  : AppColors.lightCountdownSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.gold.withAlpha(120)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Material(
              type: MaterialType.transparency,
              child: ListTile(
              leading: const Icon(
                Icons.person_outline_rounded,
                color: AppColors.gold,
                size: 22,
              ),
              title: Text(
                t('الملف الشخصي', 'Profile'),
                // نفس درجة خط عناوين باقي المستطيلات وحجمه ووزنه.
                style: const TextStyle(
                  color: AppColors.cream,
                  fontSize: 15.5,
                  height: 1.3,
                  fontWeight: FontWeight.w800,
                ),
              ),
              trailing: const Icon(
                Icons.chevron_left_rounded,
                color: AppColors.cream,
              ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (BuildContext context) => const ProfileScreen(),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // 1) المكان وطريقة حساب الصلاة + الأذان + المتقدمة (منقولة).
          _section(
            context,
            index: 1,
            title: t('المكان وطريقة حساب الصلاة', 'Place and calculation method'),
            icon: Icons.public_rounded,
            children: <Widget>[
              PrayerTimesScreen(
                key: _prayerSettingsKey,
                embeddedSettings: true,
              ),
              const Divider(height: 24),
              _switchRow(
                context,
                state,
                label: t(
                  'قفل الأذان عند قلب الهاتف',
                  'Stop adhan by flipping the phone',
                ),
                key: 'stopByFlip',
                fallback: true,
              ),
              _switchRow(
                context,
                state,
                label: t(
                  'قفل الأذان عند الضغط على أزرار التحكم بالصوت',
                  'Stop adhan with the volume buttons',
                ),
                key: 'stopByVolume',
                fallback: false,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 2) سمات البرنامج.
          _section(
            context,
            index: 2,
            title: t('سمات البرنامج', 'App themes'),
            icon: Icons.palette_outlined,
            children: <Widget>[
              _radioRow(
                context,
                label: t('الخلفية الفاتحة', 'Light background'),
                selected: state.themeMode == ThemeMode.light,
                onTap: () => state.setThemeMode(ThemeMode.light),
              ),
              _radioRow(
                context,
                label: t('الخلفية الداكنة', 'Dark background'),
                selected: state.themeMode == ThemeMode.dark,
                onTap: () => state.setThemeMode(ThemeMode.dark),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 3) يوم الجمعة والصلاة على النبي.
          _section(
            context,
            index: 3,
            title: t(
              'يوم الجمعة والصلاة على النبي',
              'Friday and blessings on the Prophet',
            ),
            icon: Icons.favorite_outline_rounded,
            children: <Widget>[
              _switchRow(
                context,
                state,
                label: t(
                  'تفعيل تنبيه الصلاة على النبي محمد',
                  'Enable blessings reminder',
                ),
                key: 'salawatEnabled',
                fallback: true,
              ),
              _switchRow(
                context,
                state,
                label: t(
                  'تنبيه الصلاة على النبي محمد يوم الجمعة',
                  'Blessings reminder on Friday',
                ),
                key: 'salawatFriday',
                fallback: true,
              ),
              _switchRow(
                context,
                state,
                label: t(
                  'تنبيه الصلاة على النبي محمد جميع أيام الأسبوع',
                  'Blessings reminder all week',
                ),
                key: 'salawatAllWeek',
                fallback: true,
              ),
              _dropdownRow(
                context,
                state,
                label: t('عدد مرات التنبيه في اليوم', 'Reminders per day'),
                options: <String>[
                  t('3 مرات', '3 times'),
                  t('5 مرات', '5 times'),
                  t('7 مرات', '7 times'),
                ],
                selected: switch (_int(state, 'salawatCount', 3)) {
                  5 => 1,
                  7 => 2,
                  _ => 0,
                },
                onChanged: (int i) => state.updateAdhanSetting(
                  'salawatCount',
                  <int>[3, 5, 7][i],
                ),
              ),
              _dropdownRow(
                context,
                state,
                label: t(
                  'صوت الصلاة على النبي محمد',
                  'Blessings reminder sound',
                ),
                options: <String>[
                  t('صلِّ على محمد', 'Salli ala Muhammad'),
                  t(
                    'لا تنس ذكر الله وصلِّ على محمد',
                    'Do not forget Allah, salli ala Muhammad',
                  ),
                  t(
                    'صلوات طفل من المدينة المنورة',
                    'Salawat by a child of Madinah',
                  ),
                  t(
                    'اللهم صلِّ على محمد بصوت القارئ محمد جمعة',
                    'Allahumma salli ala Muhammad by Muhammad Jumah',
                  ),
                  t(
                    'اللهم صلِّ على محمد وعلى أزواجه وذريته بصوت القارئ محمد جمعة',
                    'Salawat on his wives and offspring by Muhammad Jumah',
                  ),
                ],
                selected: _int(state, 'salawatSound', 3).clamp(0, 4),
                previewAsset: _salawatAssets[
                    _int(state, 'salawatSound', 3).clamp(0, 4)],
                onChanged: (int i) {
                  state.updateAdhanSetting('salawatSound', i);
                  unawaited(_playPreview(_salawatAssets[i]));
                },
              ),
              const Divider(height: 24),
              _switchRow(
                context,
                state,
                label: t(
                  'تذكير بقراءة سورة الكهف',
                  'Reminder to read Surah Al-Kahf',
                ),
                key: 'kahfEnabled',
                fallback: true,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        t('ميعاد التذكير', 'Reminder time'),
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 14.5,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => _pickTime(
                        context,
                        state,
                        'kahfMinutes',
                        _int(state, 'kahfMinutes', 540),
                      ),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: colors.outlineVariant),
                        ),
                        child: Text(
                          _formatMinutes(
                            _int(state, 'kahfMinutes', 540),
                            isArabic,
                          ),
                          style: TextStyle(
                            color: colors.onSurface,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 4) الودجت والإشعارات المستمرة: مقفول افتراضيًا،
          // ولا يوقف تنبيهات الصلاة على النبي أو غيرها.
          _section(
            context,
            index: 4,
            title: t(
              'إعدادات الودجت والإشعارات المستمرة',
              'Widget and persistent notifications',
            ),
            icon: Icons.notifications_active_outlined,
            children: <Widget>[
              _switchRow(
                context,
                state,
                label: t(
                  'عرض إشعار دائم بموعد الصلاة التالية',
                  'Show persistent next-prayer notification',
                ),
                key: 'persistentNotification',
                fallback: false,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 5) الشروق والضحى وقيام الليل.
          _section(
            context,
            index: 5,
            title: t(
              'الشروق والضحى وقيام الليل',
              'Sunrise, Duha and qiyam al-layl',
            ),
            icon: Icons.wb_sunny_outlined,
            children: <Widget>[
              _switchRow(
                context,
                state,
                label: t('تنبيه الشروق', 'Sunrise alert'),
                key: 'sunriseEnabled',
                fallback: true,
              ),
              _dropdownRow(
                context,
                state,
                label: t('صوت الشروق', 'Sunrise sound'),
                options: <String>[
                  t('صوت عصفور 1', 'Bird sound 1'),
                  t('صوت عصفور 2', 'Bird sound 2'),
                  t('صوت تنبيه دخول الأذان', 'Adhan entry alert'),
                  t('صوت تنبيه يا رب متكرر', 'Ya Rabb repeated'),
                ],
                selected: _int(state, 'sunriseSound', 0).clamp(0, 3),
                onChanged: (int i) =>
                    state.updateAdhanSetting('sunriseSound', i),
              ),
              const Divider(height: 24),
              _switchRow(
                context,
                state,
                label: t('تذكير صلاة الضحى', 'Duha prayer reminder'),
                key: 'duhaEnabled',
                fallback: false,
              ),
              _dropdownRow(
                context,
                state,
                label: t('وقت تذكير الضحى', 'Duha reminder time'),
                options: <String>[
                  t('بعد الشروق بـ20 دقيقة', '20 minutes after sunrise'),
                  t('قبل الظهر بساعة', 'One hour before Dhuhr'),
                  t('قبل الظهر بساعتين', 'Two hours before Dhuhr'),
                ],
                selected: _int(state, 'duhaTime', 0).clamp(0, 2),
                onChanged: (int i) => state.updateAdhanSetting('duhaTime', i),
              ),
              _dropdownRow(
                context,
                state,
                label: t('صوت صلاة الضحى', 'Duha sound'),
                options: <String>[
                  t('بدون صوت', 'No sound'),
                  t('سورة ص - الآية 18', 'Surah Sad - ayah 18'),
                  t('سورة الضحى - الآيات 1-3', 'Surah Ad-Duha - ayahs 1-3'),
                ],
                selected: _int(state, 'duhaSound', 1).clamp(0, 2),
                onChanged: (int i) =>
                    state.updateAdhanSetting('duhaSound', i),
              ),
              const Divider(height: 24),
              _switchRow(
                context,
                state,
                label: t('تذكير قيام الليل', 'Qiyam al-layl reminder'),
                key: 'qiyamEnabled',
                fallback: false,
              ),
              _dropdownRow(
                context,
                state,
                label: t('وقت قيام الليل', 'Qiyam time'),
                options: <String>[
                  t('الثلث الأول من الليل', 'First third of the night'),
                  t('الثلث الثاني من الليل', 'Second third of the night'),
                  t('الثلث الأخير من الليل', 'Last third of the night'),
                ],
                selected: _int(state, 'qiyamThird', 2).clamp(0, 2),
                onChanged: (int i) =>
                    state.updateAdhanSetting('qiyamThird', i),
              ),
              _dropdownRow(
                context,
                state,
                label: t('نغمة قيام الليل', 'Qiyam tone'),
                options: <String>[
                  t('مشاري راشد العفاسي', 'Mishary Rashid Alafasy'),
                  t('محمد صديق المنشاوي', 'Mohamed Siddiq El-Minshawi'),
                ],
                selected: _int(state, 'qiyamTone', 0).clamp(0, 1),
                onChanged: (int i) =>
                    state.updateAdhanSetting('qiyamTone', i),
              ),
              _switchRow(
                context,
                state,
                label: t(
                  'تفعيل صامت أثناء الصلاة',
                  'Silent during prayer',
                ),
                key: 'silentDuringPrayer',
                fallback: false,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 6) الأذكار.
          _section(
            context,
            index: 6,
            title: t('الأذكار', 'Adhkar'),
            icon: Icons.menu_book_outlined,
            children: <Widget>[
              _switchRow(
                context,
                state,
                label: t(
                  'عرض شاشة الأذكار أثناء التنبيه',
                  'Show adhkar screen on alert',
                ),
                key: 'adhkarShowScreen',
                fallback: true,
              ),
              _switchRow(
                context,
                state,
                label: t(
                  'التشغيل التلقائي للأذكار الصوتية',
                  'Auto-play audio adhkar',
                ),
                key: 'adhkarAutoPlay',
                fallback: true,
              ),
              _switchRow(
                context,
                state,
                label: t('تفعيل التنبيه الصوتي', 'Enable voice alert'),
                key: 'adhkarVoiceAlert',
                fallback: true,
              ),
              _checkTimeRow(
                context,
                state,
                label: t('التنبيه بأذكار الصباح', 'Morning adhkar alert'),
                enabledKey: 'adhkarMorning',
                minutesKey: 'adhkarMorningMinutes',
                defaultMinutes: 540,
              ),
              _checkTimeRow(
                context,
                state,
                label: t('التنبيه بأذكار المساء', 'Evening adhkar alert'),
                enabledKey: 'adhkarEvening',
                minutesKey: 'adhkarEveningMinutes',
                defaultMinutes: 1140,
              ),
              _checkTimeRow(
                context,
                state,
                label: t('التنبيه بأذكار النوم', 'Sleep adhkar alert'),
                enabledKey: 'adhkarSleep',
                minutesKey: 'adhkarSleepMinutes',
                defaultMinutes: 1350,
              ),
              const Divider(height: 24),
              _switchRow(
                context,
                state,
                label: t('تفعيل الأذكار العائمة', 'Enable floating adhkar'),
                key: 'floatingAdhkar',
                fallback: false,
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 2),
                child: Text(
                  t('معدل ظهور الأذكار العائمة', 'Floating adhkar rate'),
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 14.5,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _radioRow(
                context,
                label: t('عالي — 20 فأكثر يوميًا', 'High — 20+ daily'),
                selected: _int(state, 'floatingRate', 3) == 0,
                onTap: () => state.updateAdhanSetting('floatingRate', 0),
              ),
              _radioRow(
                context,
                label: t('متوسط — 11-17 يوميًا', 'Medium — 11-17 daily'),
                selected: _int(state, 'floatingRate', 3) == 1,
                onTap: () => state.updateAdhanSetting('floatingRate', 1),
              ),
              _radioRow(
                context,
                label: t('منخفض — 5-10 يوميًا', 'Low — 5-10 daily'),
                selected: _int(state, 'floatingRate', 3) == 2,
                onTap: () => state.updateAdhanSetting('floatingRate', 2),
              ),
              _radioRow(
                context,
                label: t('نادرًا — 1-3 يوميًا', 'Rarely — 1-3 daily'),
                selected: _int(state, 'floatingRate', 3) == 3,
                onTap: () => state.updateAdhanSetting('floatingRate', 3),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 7) حول البرنامج.
          _section(
            context,
            index: 7,
            title: t('حول البرنامج', 'About the app'),
            icon: Icons.info_outline_rounded,
            children: const <Widget>[AboutScreen(embedded: true)],
          ),
          const SizedBox(height: 28),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () => _confirmResetSettings(context),
            icon: const Icon(Icons.restart_alt_rounded),
            label: Text(
              t(
                'إعادة ضبط الإعدادات للافتراضية',
                'Reset settings to defaults',
              ),
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
