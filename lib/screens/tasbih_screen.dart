import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';

/// ذكر واحد في قسم التسبيح، بلونه الثابت الذي لا يتغير.
class TasbihDhikr {
  const TasbihDhikr({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.color,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final Color color;
}

/// الأذكار المشهورة في قسم التسبيح، كل واحد بلونه الثابت.
const List<TasbihDhikr> tasbihAdhkar = <TasbihDhikr>[
  TasbihDhikr(
    id: 'subhan_allah',
    nameAr: 'سبحان الله',
    nameEn: 'Subhan Allah',
    color: Color(0xFF2E7D5B),
  ),
  TasbihDhikr(
    id: 'alhamdu_lillah',
    nameAr: 'الحمد لله',
    nameEn: 'Alhamdu Lillah',
    color: Color(0xFF2E6C9E),
  ),
  TasbihDhikr(
    id: 'allahu_akbar',
    nameAr: 'الله أكبر',
    nameEn: 'Allahu Akbar',
    color: Color(0xFFB24258),
  ),
  TasbihDhikr(
    id: 'la_ilaha_illa_allah',
    nameAr: 'لا إله إلا الله',
    nameEn: 'La ilaha illa Allah',
    color: Color(0xFF845CC4),
  ),
  TasbihDhikr(
    id: 'astaghfirullah',
    nameAr: 'أستغفر الله',
    nameEn: 'Astaghfirullah',
    color: Color(0xFFD96C2C),
  ),
  TasbihDhikr(
    id: 'salawat',
    nameAr: 'اللهم صل على محمد',
    nameEn: 'Allahumma salli ala Muhammad',
    color: Color(0xFF1F8A9E),
  ),
];

/// قسم التسبيح: مستطيلات الأذكار المشهورة، وعداد كبير لكل ذكر
/// باهتزاز أصلي قوي محسوس مع كل دوسة، وهدف ٣٣ أو ١٠٠ أو مفتوح، وانتقال
/// تلقائي للذكر التالي عند بلوغ الهدف لو فعّله المستخدم.
/// المجموع اليومي والمجموع الكلي محفوظان ولا يضيعان.
class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key, this.initialDhikrId});

  /// ذكر يفتح عداده مباشرة (من الأمر الصوتي باسمه).
  final String? initialDhikrId;

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  static const MethodChannel _nativeChannel = MethodChannel(
    'rafiq_al_darb/native',
  );

  SharedPreferences? _prefs;
  bool _loading = true;

  /// الذكر المفتوح عداده الآن، وnull يعني قائمة الأذكار.
  TasbihDhikr? _selected;
  final Map<String, int> _counts = <String, int>{};
  int _dailyTotal = 0;
  int _grandTotal = 0;

  /// الهدف: ٣٣ أو ١٠٠، وصفر يعني مفتوح بلا هدف.
  int _target = 33;
  bool _autoNext = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  String _todayKey() {
    final DateTime now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  Future<void> _load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    for (final TasbihDhikr dhikr in tasbihAdhkar) {
      _counts[dhikr.id] = prefs.getInt('tasbih_count_${dhikr.id}') ?? 0;
    }
    _grandTotal = prefs.getInt('tasbih_grand_total') ?? 0;
    if (prefs.getString('tasbih_daily_date') == _todayKey()) {
      _dailyTotal = prefs.getInt('tasbih_daily_total') ?? 0;
    } else {
      // يوم جديد: المجموع اليومي يبدأ من صفر، والكلي محفوظ كما هو.
      _dailyTotal = 0;
      await prefs.setString('tasbih_daily_date', _todayKey());
      await prefs.setInt('tasbih_daily_total', 0);
    }
    _target = prefs.getInt('tasbih_target') ?? 33;
    _autoNext = prefs.getBool('tasbih_auto_next') ?? false;
    if (widget.initialDhikrId != null) {
      for (final TasbihDhikr dhikr in tasbihAdhkar) {
        if (dhikr.id == widget.initialDhikrId) _selected = dhikr;
      }
    }
    if (!mounted) return;
    setState(() {
      _prefs = prefs;
      _loading = false;
    });
  }

  Future<void> _save() async {
    final SharedPreferences? prefs = _prefs;
    if (prefs == null) return;
    for (final TasbihDhikr dhikr in tasbihAdhkar) {
      await prefs.setInt('tasbih_count_${dhikr.id}', _counts[dhikr.id] ?? 0);
    }
    await prefs.setInt('tasbih_daily_total', _dailyTotal);
    await prefs.setString('tasbih_daily_date', _todayKey());
    await prefs.setInt('tasbih_grand_total', _grandTotal);
    await prefs.setInt('tasbih_target', _target);
    await prefs.setBool('tasbih_auto_next', _autoNext);
  }

  String _number(int value, bool ar) {
    if (!ar) return value.toString();
    const List<String> digits = <String>[
      '٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩',
    ];
    return value
        .toString()
        .split('')
        .map((String d) => digits[int.parse(d)])
        .join();
  }

  Future<void> _vibrateTasbih({required bool goal}) async {
    try {
      final bool? vibrated = await _nativeChannel.invokeMethod<bool>(
        'tasbihVibrate',
        <String, bool>{'goal': goal},
      );
      if (vibrated == true) return;
    } on MissingPluginException {
      // نسخة أقدم من القناة الأصلية: نستخدم أقوى اهتزاز متاح في Flutter.
    } on PlatformException {
      // لو الجهاز رفض الاهتزاز الأصلي، لا نعطل العد ونستخدم البديل.
    }
    await HapticFeedback.vibrate();
    await HapticFeedback.heavyImpact();
  }

  void _increment() {
    final TasbihDhikr? dhikr = _selected;
    if (dhikr == null) return;
    final int next = (_counts[dhikr.id] ?? 0) + 1;
    setState(() {
      _counts[dhikr.id] = next;
      _dailyTotal += 1;
      _grandTotal += 1;
    });
    unawaited(_save());
    // بلوغ الهدف أو تجاوزه: العدد المحفوظ قد يكون عدّى الهدف أصلًا
    // قبل تفعيل الانتقال أو قبل تغيير الهدف، فالمساواة وحدها لا تكفي
    // وإلا لن ينتقل أبدًا. مع الانتقال المفعّل أي دوسة عند الهدف أو
    // بعده تنقل للذكر التالي، ومن غيره اهتزاز الإكمال عند المساواة فقط.
    final bool reachedGoal = _target > 0 && next >= _target;
    if (reachedGoal && (_autoNext || next == _target)) {
      // بلوغ الهدف: ثلاث نبضات أصلية أطول وأقوى بوضوح من تكة
      // كل تسبيحة، وانتقال للذكر التالي لو مفعّل.
      unawaited(_vibrateTasbih(goal: true));
      if (_autoNext) {
        final int index = tasbihAdhkar.indexOf(dhikr);
        final TasbihDhikr following =
            tasbihAdhkar[(index + 1) % tasbihAdhkar.length];
        setState(() {
          _selected = following;
          if ((_counts[following.id] ?? 0) >= _target) {
            _counts[following.id] = 0;
          }
        });
        unawaited(_save());
      }
    } else {
      // تكة كل تسبيحة: اهتزاز أصلي بأقصى قوة متاحة، محسوس بوضوح
      // مع كل دوسة فالمستخدم يحس إنه عدّ فعلًا.
      unawaited(_vibrateTasbih(goal: false));
    }
  }

  void _resetCounter() {
    final TasbihDhikr? dhikr = _selected;
    if (dhikr == null) return;
    setState(() {
      _counts[dhikr.id] = 0;
    });
    unawaited(_save());
    unawaited(HapticFeedback.mediumImpact());
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final bool ar = strings.isArabic;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color bg = dark ? AppColors.deepGreen : const Color(0xFFF7F0E2);
    final Color title = dark ? AppColors.cream : const Color(0xFF1D3A4D);
    final Color sub = dark ? const Color(0xFFCBBF9F) : const Color(0xFF5E7484);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: title,
        elevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.grain_rounded, color: Color(0xFF845CC4)),
            const SizedBox(width: 8),
            Text(
              ar ? 'التسبيح' : 'Tasbih',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _selected == null
              ? _buildList(ar, title, sub)
              : _buildCounter(ar, title, sub),
    );
  }

  Widget _buildList(bool ar, Color title, Color sub) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF845CC4).withAlpha(36),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.gold.withAlpha(110)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: <Widget>[
              _totalBox(
                ar ? 'مجموع اليوم' : 'Today',
                _number(_dailyTotal, ar),
                title,
                sub,
              ),
              _totalBox(
                ar ? 'المجموع الكلي' : 'All time',
                _number(_grandTotal, ar),
                title,
                sub,
              ),
            ],
          ),
        ),
        for (final TasbihDhikr dhikr in tasbihAdhkar)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: dhikr.color,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.gold.withAlpha(90)),
            ),
            child: ListTile(
              leading: const Icon(
                Icons.grain_rounded,
                color: Colors.white,
                size: 28,
              ),
              title: Text(
                ar ? dhikr.nameAr : dhikr.nameEn,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              subtitle: Text(
                ar
                    ? 'العدد المحفوظ: ${_number(_counts[dhikr.id] ?? 0, ar)}'
                    : 'Saved count: ${_counts[dhikr.id] ?? 0}',
                style: const TextStyle(color: Color(0xFFE8E2D2), fontSize: 14),
              ),
              trailing: const Icon(
                Icons.arrow_forward_ios_rounded,
                color: Colors.white,
                size: 18,
              ),
              onTap: () {
                setState(() {
                  _selected = dhikr;
                });
              },
            ),
          ),
      ],
    );
  }

  Widget _totalBox(String label, String value, Color title, Color sub) {
    return Column(
      children: <Widget>[
        Text(
          value,
          style: TextStyle(
            color: title,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(label, style: TextStyle(color: sub, fontSize: 14)),
      ],
    );
  }

  Widget _buildCounter(bool ar, Color title, Color sub) {
    final TasbihDhikr dhikr = _selected!;
    final int count = _counts[dhikr.id] ?? 0;
    final double progress =
        _target > 0 ? (count / _target).clamp(0.0, 1.0) : 0.0;

    Widget targetChip(int value, String label) {
      final bool chosen = _target == value;
      return ChoiceChip(
        label: Text(label),
        selected: chosen,
        selectedColor: dhikr.color,
        labelStyle: TextStyle(
          color: chosen ? Colors.white : title,
          fontWeight: FontWeight.w700,
        ),
        onSelected: (_) {
          setState(() {
            _target = value;
          });
          unawaited(_save());
        },
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              IconButton(
                icon: Icon(Icons.list_rounded, color: title),
                tooltip: ar ? 'كل الأذكار' : 'All adhkar',
                onPressed: () {
                  setState(() {
                    _selected = null;
                  });
                },
              ),
              Expanded(
                child: Text(
                  ar ? dhikr.nameAr : dhikr.nameEn,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: dhikr.color,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            alignment: WrapAlignment.center,
            children: <Widget>[
              targetChip(33, _number(33, ar)),
              targetChip(100, _number(100, ar)),
              targetChip(0, ar ? 'مفتوح' : 'Open'),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _increment,
              child: Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    SizedBox(
                      width: 250,
                      height: 250,
                      child: CircularProgressIndicator(
                        value: _target > 0 ? progress : null,
                        strokeWidth: 12,
                        color: dhikr.color,
                        backgroundColor: dhikr.color.withAlpha(46),
                      ),
                    ),
                    Container(
                      width: 216,
                      height: 216,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: dhikr.color,
                        border: Border.all(
                          color: AppColors.gold.withAlpha(140),
                          width: 2,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Text(
                            _number(count, ar),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 64,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            _target > 0
                                ? (ar
                                    ? 'من ${_number(_target, ar)}'
                                    : 'of $_target')
                                : (ar ? 'دوس للعد' : 'Tap to count'),
                            style: const TextStyle(
                              color: Color(0xFFE8E2D2),
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: <Widget>[
              _totalBox(
                ar ? 'مجموع اليوم' : 'Today',
                _number(_dailyTotal, ar),
                title,
                sub,
              ),
              _totalBox(
                ar ? 'المجموع الكلي' : 'All time',
                _number(_grandTotal, ar),
                title,
                sub,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            runSpacing: 4,
            children: <Widget>[
              Text(
                ar ? 'الانتقال للذكر التالي' : 'Move to next dhikr',
                style: TextStyle(color: title, fontSize: 15),
              ),
              Switch(
                value: _autoNext,
                activeThumbColor: dhikr.color,
                onChanged: (bool value) {
                  setState(() {
                    _autoNext = value;
                  });
                  unawaited(_save());
                },
              ),
              Text(
                ar
                    ? (_autoNext ? 'مفعّل' : 'مقفول')
                    : (_autoNext ? 'On' : 'Off'),
                style: TextStyle(
                  color: _autoNext ? dhikr.color : sub,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _resetCounter,
                icon: const Icon(Icons.restart_alt_rounded),
                label: Text(ar ? 'تصفير العداد' : 'Reset counter'),
                style: OutlinedButton.styleFrom(foregroundColor: title),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
