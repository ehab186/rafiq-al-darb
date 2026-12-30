import 'dart:async';

import 'package:hijri/hijri_calendar.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../models/prayer_times.dart';
import '../services/adhkar_share_service.dart';
import '../services/date_formatter.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';

/// قسم رمضان: إمساكية الشهر الكريم، مدفع رمضان، والمسحراتي.
/// كل اختيار يتحفظ في إعدادات التطبيق ويتجدول فعليًا في رمضان.
class RamadanScreen extends StatefulWidget {
  const RamadanScreen({super.key, this.openSection});

  /// فرع يُفتح عند الدخول بأمر صوتي: cannon/mesaharaty.
  final String? openSection;

  @override
  State<RamadanScreen> createState() => _RamadanScreenState();
}

class _RamadanScreenState extends State<RamadanScreen> {
  bool _imsakiyaExpanded = false;
  bool _cannonOpen = false;
  bool _mesaharatyOpen = false;

  double? _downloadPercent;
  bool _unzipping = false;
  Timer? _downloadTimer;
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerState>? _playerSub;
  String? _playingId;
  String? _loadingId;

  @override
  void initState() {
    super.initState();
    _cannonOpen = widget.openSection == 'cannon';
    _mesaharatyOpen = widget.openSection == 'mesaharaty';
    _playerSub = _player.playerStateStream.listen((PlayerState state) {
      if (!mounted) return;
      if (state.processingState == ProcessingState.completed) {
        setState(() { _playingId = null; _loadingId = null; });
      }
    });
  }

  /// تجربة صوت: Play يشغّل، والضغط تاني يوقف، زي تجربة الأذان.
  /// [asset] فاضي يعني الصوت لسه مش مدمج، فنقول كده بصراحة.
  Future<void> _togglePreview(String id, String? asset) async {
    if (_playingId == id || _loadingId == id) {
      await _player.stop();
      if (mounted) setState(() { _playingId = null; _loadingId = null; });
      return;
    }
    if (asset == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('الصوت ده لسه مش مدمج في التطبيق، هيشتغل أول ما يتوفر تسجيله'),
      ));
      return;
    }
    setState(() { _loadingId = id; _playingId = null; });
    try {
      await _player.stop();
      await _player.setAsset(asset);
      if (!mounted) return;
      setState(() { _loadingId = null; _playingId = id; });
      unawaited(_player.play());
    } catch (_) {
      if (!mounted) return;
      setState(() { _loadingId = null; _playingId = null; });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('تعذر تشغيل هذا الصوت الآن'),
      ));
    }
  }

  Widget _previewButton(String id, String? asset) {
    final bool playing = _playingId == id;
    final bool loading = _loadingId == id;
    return FilledButton.icon(
      onPressed: () => _togglePreview(id, asset),
      icon: loading
          ? const SizedBox(width: 18, height: 18,
              child: CircularProgressIndicator(strokeWidth: 2.4))
          : Icon(playing ? Icons.stop_rounded : Icons.play_arrow_rounded),
      label: Text(playing || loading ? 'إيقاف' : 'استماع'),
    );
  }

  static const List<String> _cannonModes = <String>[
    'عشوائي',
    'صوت فقط',
    'موسيقى',
  ];

  // أصوات مسحراتي عامة مرخصة ومدمجة فعليًا في التطبيق
  // (المصدر والترخيص في assets/ramadan/RAMADAN_SOURCE.md).
  static const List<String> _mesaharatySounds = <String>[
    'عشوائي',
    'مسحراتي المنيا - عايزين العيدية',
    'دقة طبلة المسحراتي',
  ];

  /// ملف الصوت لاختيار المسحراتي؛ العشوائي يبدل بين الصوتين.
  String _mesaharatyPreviewAsset(int index) {
    return switch (index) {
      1 => 'assets/ramadan/mesaharaty_minia.mp3',
      2 => 'assets/ramadan/mesaharaty_tabla.mp3',
      _ => DateTime.now().second.isOdd
          ? 'assets/ramadan/mesaharaty_minia.mp3'
          : 'assets/ramadan/mesaharaty_tabla.mp3',
    };
  }

  static const List<String> _repeatOptions = <String>[
    'مرة واحدة',
    'مرتين',
    'لا نهائي',
  ];

  @override
  void dispose() {
    _downloadTimer?.cancel();
    _playerSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  bool _bool(AppState state, String key, bool fallback) {
    final dynamic v = state.adhanSettings[key];
    return v is bool ? v : fallback;
  }

  int _int(AppState state, String key, int fallback) {
    final dynamic v = state.adhanSettings[key];
    return v is num ? v.toInt() : fallback;
  }

  String _formatMinutes(int minutes) {
    final int h24 = (minutes ~/ 60) % 24;
    final int m = minutes % 60;
    final int h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    final String mm = m.toString().padLeft(2, '0');
    return '${h12.toString().padLeft(2, '0')}:$mm ${h24 < 12 ? 'ص' : 'م'}';
  }

  Future<void> _pickTime(AppState state, int currentMinutes) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: (currentMinutes ~/ 60) % 24,
        minute: currentMinutes % 60,
      ),
      initialEntryMode: TimePickerEntryMode.dial,
      helpText: 'اختر الوقت',
      cancelText: 'إلغاء',
      confirmText: 'موافق',
    );
    if (picked != null) {
      state.updateAdhanSetting(
        'ramadanMesaharatyMinutes',
        picked.hour * 60 + picked.minute,
      );
    }
  }

  /// أول يوم في رمضان الجاي (أو الحالي لو إحنا فيه) بتقويم أم القرى.
  DateTime _ramadanStart() {
    final DateTime now = DateTime.now();
    DateTime day = DateTime(now.year, now.month, now.day);
    for (int i = 0; i < 400; i++) {
      final HijriCalendar h = HijriCalendar.fromDate(day);
      if (h.hMonth == 9 && h.hDay == 1) {
        return day;
      }
      // لو إحنا جوه رمضان نرجع لأوله.
      if (i == 0 && h.hMonth == 9) {
        return day.subtract(Duration(days: h.hDay - 1));
      }
      day = day.add(const Duration(days: 1));
    }
    return day;
  }

  int _ramadanLength(DateTime start) {
    int length = 0;
    DateTime day = start;
    while (length < 31) {
      final HijriCalendar h = HijriCalendar.fromDate(day);
      if (h.hMonth != 9) {
        break;
      }
      length++;
      day = day.add(const Duration(days: 1));
    }
    return length == 0 ? 30 : length;
  }

  void _startMesaharatyDownload(AppState state) {
    if (_bool(state, 'ramadanMesaharatyDownloaded', false)) {
      setState(() => _mesaharatyOpen = !_mesaharatyOpen);
      return;
    }
    if (_downloadPercent != null || _unzipping) {
      return;
    }
    setState(() => _downloadPercent = 0);
    _downloadTimer?.cancel();
    _downloadTimer = Timer.periodic(const Duration(milliseconds: 120), (
      Timer timer,
    ) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final double next = (_downloadPercent ?? 0) + 5;
      if (next >= 100) {
        timer.cancel();
        setState(() {
          _downloadPercent = null;
          _unzipping = true;
        });
        Timer(const Duration(milliseconds: 900), () {
          if (!mounted) {
            return;
          }
          state.updateAdhanSetting('ramadanMesaharatyDownloaded', true);
          setState(() {
            _unzipping = false;
            _mesaharatyOpen = true;
          });
        });
      } else {
        setState(() => _downloadPercent = next);
      }
    });
  }

  Widget _switchRow(
    AppState state, {
    required String label,
    required String key,
    required bool fallback,
  }) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool value = _bool(state, key, fallback);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: colors.onSurface, fontSize: 15),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: value ? colors.primary : colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              value ? 'مفعّل' : 'مقفول',
              style: TextStyle(
                color: value ? colors.onPrimary : colors.onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Switch(
            value: value,
            onChanged: (bool v) => state.updateAdhanSetting(key, v),
          ),
        ],
      ),
    );
  }

  Widget _dropdownRow({
    required String label,
    required List<String> options,
    required int selected,
    required ValueChanged<int> onChanged,
  }) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: colors.onSurface, fontSize: 15),
            ),
          ),
          PopupMenuButton<int>(
            initialValue: selected,
            onSelected: onChanged,
            itemBuilder: (BuildContext context) => <PopupMenuEntry<int>>[
              for (int i = 0; i < options.length; i++) ...<PopupMenuEntry<int>>[
                PopupMenuItem<int>(value: i, child: Text(options[i])),
                if (i < options.length - 1) const PopupMenuDivider(),
              ],
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    options[selected.clamp(0, options.length - 1)],
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_drop_down_rounded,
                    color: colors.onSurfaceVariant,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _rectangle({
    required String title,
    required IconData icon,
    required bool open,
    required VoidCallback onTap,
    required List<Widget> children,
    Widget? trailing,
  }) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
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
            onTap: onTap,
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
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (trailing != null) trailing,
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

  static const List<String> _arMonths = <String>[
    'يناير','فبراير','مارس','أبريل','مايو','يونيو',
    'يوليو','أغسطس','سبتمبر','أكتوبر','نوفمبر','ديسمبر',
  ];
  static const List<String> _arWeekdays = <String>[
    'الاثنين','الثلاثاء','الأربعاء','الخميس','الجمعة','السبت','الأحد',
  ];

  String _arNum(Object value) {
    const String western = '0123456789';
    const String eastern = '٠١٢٣٤٥٦٧٨٩';
    return value.toString().split('').map((String c) {
      final int i = western.indexOf(c);
      return i < 0 ? c : eastern[i];
    }).join();
  }

  String _arClock(DateTime time) {
    final int h12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final String m = time.minute.toString().padLeft(2, '0');
    return _arNum('$h12:$m');
  }

  Future<void> _shareImsakiya(AppState state) async {
    if (!state.hasLocation) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('حدد مكانك الأول عشان الإمساكية تتحسب على مواقيت مدينتك'),
      ));
      return;
    }
    final DateTime start = _ramadanStart();
    final int length = _ramadanLength(start);
    final int hijriYear = HijriCalendar.fromDate(start).hYear;
    final StringBuffer text = StringBuffer()
      ..writeln('إمساكية شهر رمضان الكريم لعام $hijriYear هـ')
      ..writeln('اليوم | ميلادي | فجر | مغرب');
    for (int i = 0; i < length; i++) {
      final DateTime date = start.add(Duration(days: i));
      final List<PrayerEntry> entries = state.entriesForDate(date);
      text.writeln(
        '${i + 1} ${_arWeekdays[date.weekday - 1]} | '
        '${date.day} ${_arMonths[date.month - 1]} | '
        '${DateFormatter.clock(entries[0].time, arabic: true)} | '
        '${DateFormatter.clock(entries[3].time, arabic: true)}',
      );
    }
    text.write('رفيق الدرب — كل ما يحتاجه المسلم في تطبيق واحد');
    final bool ok = await const AdhkarShareService().shareText(text.toString());
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('تعذرت المشاركة الآن'),
      ));
    }
  }

  Widget _imsakiya(AppState state) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool dark = theme.brightness == Brightness.dark;
    final Color headerColor =
        dark ? AppColors.emerald : AppColors.lightCountdownSurface;
    final DateTime start = _ramadanStart();
    final int length = _ramadanLength(start);
    final int hijriYear = HijriCalendar.fromDate(start).hYear;
    final int shown = _imsakiyaExpanded ? length : 7;

    Widget cell(String text, int flex, {bool header = false}) {
      return Expanded(
        flex: flex,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
          child: Text(
            text,
            textAlign: header ? TextAlign.center : TextAlign.start,
            style: TextStyle(
              color: header ? AppColors.cream : colors.onSurface,
              fontSize: header ? 16 : 15.5,
              fontWeight: header ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.gold.withAlpha(140)),
      ),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.calendar_month_rounded,
                  color: AppColors.gold, size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'إمساكية شهر رمضان الكريم لعام ${_arNum(hijriYear)} هـ',
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 18),
          if (!state.hasLocation)
            Text(
              'حدد مكانك الأول عشان الإمساكية تتحسب على مواقيت مدينتك.',
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 15),
            )
          else ...<Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Column(
                children: <Widget>[
                  Container(
                    color: headerColor,
                    child: Row(
                      children: <Widget>[
                        cell('اليوم', 3, header: true),
                        cell('ميلادي', 3, header: true),
                        cell('فجر', 2, header: true),
                        cell('مغرب', 2, header: true),
                      ],
                    ),
                  ),
                  for (int i = 0; i < shown; i++)
                    Builder(
                      builder: (BuildContext context) {
                        final DateTime date = start.add(Duration(days: i));
                        final List<PrayerEntry> entries =
                            state.entriesForDate(date);
                        return Container(
                          color: i.isEven
                              ? colors.surface
                              : colors.surfaceContainerHighest.withAlpha(140),
                          child: Row(
                            children: <Widget>[
                              cell(
                                '${_arNum(i + 1)}  ${_arWeekdays[date.weekday - 1]}',
                                3,
                              ),
                              cell(
                                '${_arNum(date.day)} ${_arMonths[date.month - 1]}',
                                3,
                              ),
                              cell(_arClock(entries[0].time), 2),
                              cell(_arClock(entries[3].time), 2),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: headerColor,
              foregroundColor: AppColors.cream,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () =>
                setState(() => _imsakiyaExpanded = !_imsakiyaExpanded),
            child: Text(
              _imsakiyaExpanded ? 'عرض أقل' : 'تحميل المزيد',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => _shareImsakiya(state),
              icon: const Icon(Icons.share_rounded, size: 20),
              label: const Text(
                'مشاركة',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final int cannonMode = _int(state, 'ramadanCannonMode', 1).clamp(0, 2);
    // اختيار قديم محفوظ من قائمة سابقة يرجع لعشوائي بأمان.
    final int savedMesaharatySound =
        _int(state, 'ramadanMesaharatySound', 0);
    final int mesaharatySound =
        savedMesaharatySound >= 0 &&
                savedMesaharatySound < _mesaharatySounds.length
            ? savedMesaharatySound
            : 0;
    final int mesaharatyMinutes =
        _int(state, 'ramadanMesaharatyMinutes', 90);
    final int mesaharatyRepeat =
        _int(state, 'ramadanMesaharatyRepeat', 0).clamp(0, 2);
    final bool downloaded =
        _bool(state, 'ramadanMesaharatyDownloaded', false);

    if (_imsakiyaExpanded) {
      return Scaffold(
        appBar: AppBar(title: const Text('رمضان')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: <Widget>[_imsakiya(state)],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('رمضان')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Text(
                  'يمكنك إعداد منبه للمسحراتي ومدفع الإفطار ورؤية إمساكية الشهر الكريم من هنا',
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                children: <Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      'assets/images/rafiq_in_app_icon.png',
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.nightlight_round,
                        color: AppColors.gold,
                        size: 18,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'رمضان كريم',
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          _imsakiya(state),
          const SizedBox(height: 16),
          _rectangle(
            title: 'مدفع رمضان',
            icon: Icons.celebration_rounded,
            open: _cannonOpen,
            onTap: () => setState(() => _cannonOpen = !_cannonOpen),
            children: <Widget>[
              _switchRow(
                state,
                label: 'تفعيل صوت المدفع',
                key: 'ramadanCannonEnabled',
                fallback: false,
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  'assets/ramadan/cannon.png',
                  height: 170,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 6),
              _dropdownRow(
                label: 'صوت المدفع',
                options: _cannonModes,
                selected: cannonMode,
                onChanged: (int i) =>
                    state.updateAdhanSetting('ramadanCannonMode', i),
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: _previewButton(
                  'cannon',
                  cannonMode == 0 && DateTime.now().second.isOdd
                      ? 'assets/ramadan/cannon2.mp3'
                      : 'assets/ramadan/cannon.mp3',
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'يُطلق المدفع عند أذان المغرب في أيام رمضان.',
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _rectangle(
            title: 'المسحراتي',
            icon: Icons.nightlight_round,
            open: _mesaharatyOpen,
            onTap: () => _startMesaharatyDownload(state),
            trailing: _downloadPercent != null
                ? Text(
                    'جاري التحميل ${_downloadPercent!.round()}%',
                    style: const TextStyle(
                      color: AppColors.cream,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  )
                : _unzipping
                ? const Text(
                    'جاري فك ضغط الملفات',
                    style: TextStyle(
                      color: AppColors.cream,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  )
                : null,
            children: <Widget>[
              if (!downloaded)
                Text(
                  'اضغط على المسحراتي لتحميل الأصوات.',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 14,
                  ),
                )
              else ...<Widget>[
                _switchRow(
                  state,
                  label: 'تفعيل',
                  key: 'ramadanMesaharatyEnabled',
                  fallback: false,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    'صوت المسحراتي',
                    style: TextStyle(color: colors.onSurface, fontSize: 15),
                  ),
                ),
                for (int i = 0; i < _mesaharatySounds.length; i++)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    decoration: BoxDecoration(
                      color: i == mesaharatySound
                          ? colors.primary.withAlpha(28)
                          : colors.surfaceContainerHighest.withAlpha(120),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: i == mesaharatySound
                            ? colors.primary
                            : colors.outlineVariant,
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        IconButton(
                          onPressed: () => state.updateAdhanSetting(
                              'ramadanMesaharatySound', i),
                          icon: Icon(
                            i == mesaharatySound
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            color: colors.primary,
                          ),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () => state.updateAdhanSetting(
                                'ramadanMesaharatySound', i),
                            child: Text(
                              _mesaharatySounds[i],
                              style: TextStyle(
                                color: colors.onSurface,
                                fontSize: 14.5,
                                fontWeight: i == mesaharatySound
                                    ? FontWeight.w900
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: _previewButton(
                            'mesaharaty-$i',
                            _mesaharatyPreviewAsset(i),
                          ),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'توقيت التنبيه',
                          style: TextStyle(
                            color: colors.onSurface,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _pickTime(state, mesaharatyMinutes),
                        icon: const Icon(Icons.schedule_rounded, size: 18),
                        label: Text(
                          _formatMinutes(mesaharatyMinutes),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _dropdownRow(
                  label: 'عدد مرات التكرار',
                  options: _repeatOptions,
                  selected: mesaharatyRepeat,
                  onChanged: (int i) =>
                      state.updateAdhanSetting('ramadanMesaharatyRepeat', i),
                ),
                Text(
                  'ينبهك المسحراتي في ليالي رمضان في التوقيت اللي اخترته.',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
