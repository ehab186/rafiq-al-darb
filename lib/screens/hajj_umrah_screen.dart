import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, HapticFeedback, MethodChannel, MissingPluginException, PlatformException, rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_strings.dart';
import '../services/adhkar_share_service.dart';
import '../theme/app_colors.dart';

/// قسم «الحج والعمرة»: دليل ومرافق الحج والعمرة.
/// العمرة (خطوة بخطوة)، الحج (خطوة بخطوة)، عدادات المناسك،
/// التجهيزات والإرشادات. المحتوى مدمج في التطبيق ويعمل بدون
/// إنترنت، ومصادره موثقة في assets/hajj/HAJJ_UMRAH_SOURCE.md.

class HajjStep {
  const HajjStep({
    required this.id,
    required this.title,
    required this.badge,
    required this.warning,
    required this.body,
    required this.points,
    required this.dua,
    required this.duaSource,
  });

  final String id;
  final String title;
  final String badge;
  final bool warning;
  final List<String> body;
  final List<String> points;
  final String dua;
  final String duaSource;
}

class HajjSection {
  const HajjSection({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.steps,
  });

  final String id;
  final String title;
  final String subtitle;
  final List<HajjStep> steps;
}

abstract final class HajjData {
  static List<HajjSection>? _cache;

  static Future<List<HajjSection>> load() async {
    final List<HajjSection>? cached = _cache;
    if (cached != null) return cached;
    final String raw =
        await rootBundle.loadString('assets/hajj/hajj_umrah.json');
    final Map<String, dynamic> json =
        jsonDecode(raw) as Map<String, dynamic>;
    final List<HajjSection> sections = <HajjSection>[
      for (final dynamic s in json['sections'] as List<dynamic>)
        HajjSection(
          id: (s as Map<String, dynamic>)['id'] as String,
          title: s['title'] as String,
          subtitle: s['subtitle'] as String? ?? '',
          steps: <HajjStep>[
            for (final dynamic st in s['steps'] as List<dynamic>)
              HajjStep(
                id: (st as Map<String, dynamic>)['id'] as String,
                title: st['title'] as String,
                badge: st['badge'] as String? ?? '',
                warning: st['warning'] as bool? ?? false,
                body: <String>[
                  for (final dynamic p in st['body'] as List<dynamic>? ??
                      const <dynamic>[])
                    p as String,
                ],
                points: <String>[
                  for (final dynamic p in st['points'] as List<dynamic>? ??
                      const <dynamic>[])
                    p as String,
                ],
                dua: st['dua'] as String? ?? '',
                duaSource: st['duaSource'] as String? ?? '',
              ),
          ],
        ),
    ];
    _cache = sections;
    return sections;
  }
}

const Map<String, IconData> _sectionIcons = <String, IconData>{
  'umrah': Icons.mosque_rounded,
  'hajj': Icons.directions_walk_rounded,
  'counters': Icons.touch_app_rounded,
  'preparation': Icons.luggage_rounded,
};

const Map<String, Color> _sectionColors = <String, Color>{
  'umrah': Color(0xFF9A7B2D),
  'hajj': Color(0xFF2E7D5B),
  'counters': Color(0xFFB24258),
  'preparation': Color(0xFF2E6C9E),
};

Future<void> _saveLast(String sectionId, String stepId, String title) async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  await prefs.setString('hajj_last_section', sectionId);
  await prefs.setString('hajj_last_step', stepId);
  await prefs.setString('hajj_last_title', title);
}

String _arabicNumber(int value, bool ar) {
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

String _normalizeSearch(String text) {
  String t = text.toLowerCase();
  t = t.replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '');
  return t
      .replaceAll('إ', 'ا')
      .replaceAll('أ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي')
      .replaceAll('ذ', 'ز');
}

class _Palette {
  const _Palette._({
    required this.dark,
    required this.bg,
    required this.card,
    required this.title,
    required this.body,
    required this.muted,
  });

  factory _Palette(bool dark) {
    return _Palette._(
      dark: dark,
      bg: dark ? AppColors.deepGreen : const Color(0xFFF7F0E2),
      card: dark ? AppColors.forestGreen : const Color(0xFFFFFCF5),
      title: dark ? AppColors.cream : const Color(0xFF16303F),
      body: dark ? const Color(0xFFF0E7D2) : const Color(0xFF24352C),
      muted: dark ? const Color(0xFFCBD6C6) : const Color(0xFF46564B),
    );
  }

  final bool dark;
  final Color bg;
  final Color card;
  final Color title;
  final Color body;
  final Color muted;

  Color accentFor(Color color) {
    return dark
        ? Color.lerp(color, Colors.white, 0.52)!
        : Color.lerp(color, Colors.black, 0.14)!;
  }
}

Widget _searchField({
  required bool dark,
  required String hint,
  required ValueChanged<String> onChanged,
}) {
  return TextField(
    onChanged: onChanged,
    style: TextStyle(
      color: dark ? AppColors.cream : const Color(0xFF24352C),
      fontSize: 15,
    ),
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: dark ? const Color(0xFFCBD6C6) : const Color(0xFF46564B),
        fontSize: 14.5,
      ),
      isDense: true,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      prefixIcon: const Icon(Icons.search_rounded, size: 21),
      prefixIconConstraints:
          const BoxConstraints(minWidth: 42, minHeight: 40),
      filled: true,
      fillColor: dark ? AppColors.forestGreen : const Color(0xFFFFFCF5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.gold),
      ),
    ),
  );
}

/// الصفحة الرئيسية لقسم الحج والعمرة.
class HajjUmrahScreen extends StatefulWidget {
  const HajjUmrahScreen({
    super.key,
    this.initialSectionId,
    this.resumeLast = false,
  });

  /// فرع يفتح مباشرة من الأمر الصوتي:
  /// umrah أو hajj أو counters أو preparation.
  final String? initialSectionId;
  final bool resumeLast;

  @override
  State<HajjUmrahScreen> createState() => _HajjUmrahScreenState();
}

class _HajjUmrahScreenState extends State<HajjUmrahScreen> {
  List<HajjSection> _sections = <HajjSection>[];
  bool _loading = true;
  String _query = '';
  String? _lastSection;
  String? _lastStep;
  String? _lastTitle;
  bool _openedInitial = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final List<HajjSection> sections = await HajjData.load();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _sections = sections;
      _lastSection = prefs.getString('hajj_last_section');
      _lastStep = prefs.getString('hajj_last_step');
      _lastTitle = prefs.getString('hajj_last_title');
      _loading = false;
    });
    if (!_openedInitial &&
        (widget.initialSectionId != null || widget.resumeLast)) {
      _openedInitial = true;
      final String? target =
          widget.resumeLast ? _lastSection : widget.initialSectionId;
      if (target != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            unawaited(_openSection(
              target,
              initialStepId: widget.resumeLast ? _lastStep : null,
            ));
          }
        });
      }
    }
  }

  HajjSection? _sectionById(String id) {
    for (final HajjSection s in _sections) {
      if (s.id == id) return s;
    }
    return null;
  }

  Future<void> _openSection(String id, {String? initialStepId}) async {
    if (id == 'counters') {
      await _saveLast('counters', '', 'عدادات المناسك');
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const HajjCountersScreen(),
        ),
      );
    } else {
      final HajjSection? section = _sectionById(id);
      if (section == null) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => HajjGuideScreen(
            section: section,
            initialStepId: initialStepId,
          ),
        ),
      );
    }
    if (mounted) unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final bool ar = strings.isArabic;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final _Palette palette = _Palette(dark);

    // المستطيلات الأربعة مرتبة حسب الأولوية والأهمية:
    // العمرة، الحج، عدادات المناسك، التجهيزات والإرشادات.
    final List<_CardData> cards = <_CardData>[
      _CardData(
        id: 'umrah',
        title: ar ? 'العمرة (خطوة بخطوة)' : 'Umrah (step by step)',
        subtitle: ar
            ? 'من الاستعداد قبل الإحرام إلى التحلل، بالترتيب'
            : 'From preparation before Ihram to completion',
      ),
      _CardData(
        id: 'hajj',
        title: ar ? 'الحج (خطوة بخطوة)' : 'Hajj (step by step)',
        subtitle: ar
            ? 'من يوم التروية وعرفة إلى طواف الوداع'
            : 'From the Day of Tarwiyah and Arafat to the farewell Tawaf',
      ),
      _CardData(
        id: 'counters',
        title: ar ? 'عدادات المناسك' : 'Ritual counters',
        subtitle: ar
            ? 'عدادات الطواف والسعي ورمي الجمرات، محفوظة'
            : 'Tawaf, Sa\'i and stoning counters, saved',
      ),
      _CardData(
        id: 'preparation',
        title: ar ? 'التجهيزات والإرشادات' : 'Preparation and guidance',
        subtitle: ar
            ? 'استعداد شرعي وصحي وتنظيمي قبل الرحلة وأثناءها'
            : 'Religious, health and practical preparation',
      ),
    ];

    final String q = _normalizeSearch(_query.trim());
    final List<_SearchHit> results = <_SearchHit>[
      if (q.isNotEmpty)
        for (final HajjSection section in _sections)
          for (final HajjStep step in section.steps)
            if (_normalizeSearch(
                  '${step.title} ${step.badge} ${step.body.join(' ')}',
                ).contains(q))
              _SearchHit(section: section, step: step),
    ];

    return Scaffold(
      backgroundColor: palette.bg,
      appBar: AppBar(
        backgroundColor: palette.bg,
        foregroundColor: palette.title,
        elevation: 0,
        title: Text(
          ar ? 'الحج والعمرة' : 'Hajj and Umrah',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: <Widget>[
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    ar
                        ? 'دليل ومرافق الحج والعمرة'
                        : 'Hajj and Umrah guide and companion',
                    maxLines: 1,
                    style: TextStyle(
                      color: palette.title,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  ar
                      ? 'خطوات المناسك مرتبة، بأذكارها الموثقة، وعداداتها، وتجهيزات الرحلة'
                      : 'The rites in order, with their documented supplications, counters and travel preparation',
                  style: TextStyle(color: palette.muted, fontSize: 14.5),
                ),
                const SizedBox(height: 14),
                _searchField(
                  dark: dark,
                  hint: ar
                      ? 'ابحث في خطوات الحج والعمرة'
                      : 'Search Hajj and Umrah steps',
                  onChanged: (String v) => setState(() => _query = v),
                ),
                if (q.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 14),
                  if (results.isEmpty)
                    Text(
                      ar
                          ? 'لا توجد نتائج مطابقة لبحثك'
                          : 'No results match your search',
                      style: TextStyle(color: palette.muted, fontSize: 15),
                    )
                  else
                    for (final _SearchHit r in results)
                      Card(
                        color: palette.card,
                        child: ListTile(
                          leading: Icon(
                            _sectionIcons[r.section.id] ??
                                Icons.mosque_rounded,
                            color: palette.accentFor(
                              _sectionColors[r.section.id] ??
                                  const Color(0xFF9A7B2D),
                            ),
                          ),
                          title: Text(
                            r.step.title,
                            style: TextStyle(
                              color: palette.title,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            r.section.title,
                            style: TextStyle(color: palette.muted),
                          ),
                          trailing: Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: palette.title,
                            size: 18,
                          ),
                          onTap: () => unawaited(_openSection(
                            r.section.id,
                            initialStepId: r.step.id,
                          )),
                        ),
                      ),
                ] else ...<Widget>[
                  if (_lastSection != null && _lastTitle != null) ...<Widget>[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: palette.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.gold, width: 2),
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  ar
                                      ? 'استئناف آخر موضع'
                                      : 'Resume where you left off',
                                  style: TextStyle(
                                    color: palette.title,
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _lastTitle!,
                                  style: TextStyle(
                                    color: palette.muted,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton(
                            onPressed: () => unawaited(_openSection(
                              _lastSection!,
                              initialStepId: _lastStep,
                            )),
                            child: Text(ar ? 'استئناف' : 'Resume'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  for (final _CardData c in cards) ...<Widget>[
                    _SectionCard(
                      title: c.title,
                      subtitle: c.subtitle,
                      icon: _sectionIcons[c.id]!,
                      color: _sectionColors[c.id]!,
                      palette: palette,
                      onTap: () => unawaited(_openSection(c.id)),
                    ),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    ar
                        ? 'هذا الدليل تعليمي مختصر، ومسائل الحالات الخاصة تُسأل فيها جهات الفتوى الموثوقة، والمتطلبات التنظيمية والصحية تُراجع من القنوات الرسمية قبل السفر.'
                        : 'This is a brief educational guide. Ask trusted fatwa bodies about individual cases, and check official channels for current travel and health requirements.',
                    style: TextStyle(
                      color: palette.muted,
                      fontSize: 13.5,
                      height: 1.6,
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _CardData {
  const _CardData({required this.id, required this.title, required this.subtitle});
  final String id;
  final String title;
  final String subtitle;
}

class _SearchHit {
  const _SearchHit({required this.section, required this.step});
  final HajjSection section;
  final HajjStep step;
}

class _CounterData {
  const _CounterData({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
  });
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.palette,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final _Palette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: color.withValues(alpha: 0.65),
              width: 1.6,
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: Colors.white, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: TextStyle(
                        color: palette.title,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: palette.muted,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: palette.title,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// صفحة خطوات قسم واحد: العمرة أو الحج أو التجهيزات.
class HajjGuideScreen extends StatefulWidget {
  const HajjGuideScreen({
    super.key,
    required this.section,
    this.initialStepId,
  });

  final HajjSection section;
  final String? initialStepId;

  @override
  State<HajjGuideScreen> createState() => _HajjGuideScreenState();
}

class _HajjGuideScreenState extends State<HajjGuideScreen> {
  final ScrollController _scroll = ScrollController();
  final Map<String, GlobalKey> _keys = <String, GlobalKey>{};
  String _query = '';
  String? _highlightStepId;

  @override
  void initState() {
    super.initState();
    _highlightStepId = widget.initialStepId;
    _scroll.addListener(_saveOffset);
    unawaited(_restore());
  }

  @override
  void dispose() {
    _scroll.removeListener(_saveOffset);
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    final HajjSection section = widget.section;
    final String? initial = widget.initialStepId;
    HajjStep? step;
    for (final HajjStep s in section.steps) {
      if (s.id == initial) step = s;
    }
    await _saveLast(
      section.id,
      step?.id ?? '',
      step == null ? section.title : '${section.title} — ${step.title}',
    );
    if (initial != null && initial.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final BuildContext? ctx = _keys[initial]?.currentContext;
        if (ctx != null) {
          unawaited(Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 450),
            alignment: 0.05,
          ));
        }
      });
      return;
    }
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final double? offset =
        prefs.getDouble('hajj_scroll_${section.id}');
    if (offset != null && offset > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.jumpTo(
            offset.clamp(0, _scroll.position.maxScrollExtent).toDouble(),
          );
        }
      });
    }
  }

  void _saveOffset() {
    if (!_scroll.hasClients) return;
    final double offset = _scroll.offset;
    unawaited(SharedPreferences.getInstance().then(
      (SharedPreferences prefs) =>
          prefs.setDouble('hajj_scroll_${widget.section.id}', offset),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final bool ar = strings.isArabic;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final _Palette palette = _Palette(dark);
    final HajjSection section = widget.section;
    final Color color =
        _sectionColors[section.id] ?? const Color(0xFF9A7B2D);
    final String q = _normalizeSearch(_query.trim());
    final List<HajjStep> steps = <HajjStep>[
      for (final HajjStep s in section.steps)
        if (q.isEmpty ||
            _normalizeSearch('${s.title} ${s.badge} ${s.body.join(' ')}')
                .contains(q))
          s,
    ];

    return Scaffold(
      backgroundColor: palette.bg,
      appBar: AppBar(
        backgroundColor: palette.bg,
        foregroundColor: palette.title,
        elevation: 0,
        title: Text(
          section.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _sectionIcons[section.id] ?? Icons.mosque_rounded,
                  color: Colors.white,
                  size: 27,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        section.title,
                        maxLines: 1,
                        style: TextStyle(
                          color: palette.title,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      section.subtitle,
                      style: TextStyle(color: palette.muted, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _searchField(
            dark: dark,
            hint: ar
                ? 'ابحث في ${section.title}'
                : 'Search in this guide',
            onChanged: (String v) => setState(() => _query = v),
          ),
          const SizedBox(height: 14),
          if (steps.isEmpty)
            Text(
              ar ? 'لا توجد نتائج مطابقة لبحثك' : 'No results match your search',
              style: TextStyle(color: palette.muted, fontSize: 15),
            ),
          for (final HajjStep step in steps) ...<Widget>[
            _StepCard(
              key: _keys.putIfAbsent(step.id, () => GlobalKey()),
              number: section.steps.indexOf(step) + 1,
              step: step,
              color: color,
              palette: palette,
              ar: ar,
              highlighted: step.id == _highlightStepId,
              onTap: () {
                setState(() => _highlightStepId = step.id);
                unawaited(_saveLast(
                  section.id,
                  step.id,
                  '${section.title} — ${step.title}',
                ));
              },
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    super.key,
    required this.number,
    required this.step,
    required this.color,
    required this.palette,
    required this.ar,
    required this.highlighted,
    required this.onTap,
  });

  final int number;
  final HajjStep step;
  final Color color;
  final _Palette palette;
  final bool ar;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool redBadge =
        step.warning || step.badge.contains('ركن');
    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: highlighted
                  ? AppColors.gold
                  : color.withValues(alpha: 0.55),
              width: highlighted ? 2.4 : 1.4,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: highlighted ? AppColors.gold : color,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _arabicNumber(number, ar),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      step.title,
                      style: TextStyle(
                        color: palette.title,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
              if (step.badge.isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: redBadge
                        ? const Color(0xFFB3261E)
                        : color.withValues(alpha: palette.dark ? 0.35 : 0.16),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: redBadge
                          ? const Color(0xFFB3261E)
                          : palette.accentFor(color),
                    ),
                  ),
                  child: Text(
                    step.badge,
                    style: TextStyle(
                      color: redBadge
                          ? Colors.white
                          : palette.accentFor(color),
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              for (final String paragraph in step.body) ...<Widget>[
                Text(
                  paragraph,
                  style: TextStyle(
                    color: palette.body,
                    fontSize: 16.5,
                    height: 1.75,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              for (final String point in step.points)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        Icons.check_circle_rounded,
                        size: 19,
                        color: palette.accentFor(color),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          point,
                          style: TextStyle(
                            color: palette.body,
                            fontSize: 15,
                            height: 1.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (step.dua.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: palette.dark
                        ? AppColors.deepGreen
                        : const Color(0xFFF3EAD2),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.gold, width: 1.6),
                  ),
                  child: Column(
                    children: <Widget>[
                      Text(
                        step.dua,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: palette.title,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          height: 1.9,
                        ),
                      ),
                      if (step.duaSource.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 8),
                        Text(
                          step.duaSource,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: palette.muted,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          IconButton(
                            tooltip: ar ? 'نسخ' : 'Copy',
                            icon: Icon(
                              Icons.copy_rounded,
                              color: palette.title,
                            ),
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(text: step.dua),
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ar ? 'تم النسخ' : 'Copied',
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                          IconButton(
                            tooltip: ar ? 'مشاركة' : 'Share',
                            icon: Icon(
                              Icons.share_rounded,
                              color: palette.title,
                            ),
                            onPressed: () => unawaited(
                              const AdhkarShareService().shareText(step.dua),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// عدادات المناسك: الطواف والسعي ورمي الجمرات، محفوظة.
class HajjCountersScreen extends StatefulWidget {
  const HajjCountersScreen({super.key});

  @override
  State<HajjCountersScreen> createState() => _HajjCountersScreenState();
}

class _HajjCountersScreenState extends State<HajjCountersScreen> {
  static const MethodChannel _nativeChannel = MethodChannel(
    'rafiq_al_darb/native',
  );

  SharedPreferences? _prefs;
  bool _loading = true;

  /// العداد المفتوح: tawaf أو sai أو jamarat.
  String _selected = 'tawaf';

  /// هدف رمي الجمرات: ٧ لجمرة واحدة أو ٢١ لليوم كاملًا.
  int _jamaratTarget = 7;

  final Map<String, int> _counts = <String, int>{
    'tawaf': 0,
    'sai': 0,
    'jamarat': 0,
  };

  int get _target => _selected == 'jamarat' ? _jamaratTarget : 7;
  int get _count => _counts[_selected] ?? 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    for (final String id in _counts.keys.toList()) {
      _counts[id] = prefs.getInt('hajj_counter_$id') ?? 0;
    }
    _selected = prefs.getString('hajj_counter_selected') ?? 'tawaf';
    if (!_counts.containsKey(_selected)) _selected = 'tawaf';
    _jamaratTarget = prefs.getInt('hajj_counter_jamarat_target') ?? 7;
    if (_jamaratTarget != 7 && _jamaratTarget != 21) _jamaratTarget = 7;
    if (!mounted) return;
    setState(() {
      _prefs = prefs;
      _loading = false;
    });
  }

  Future<void> _save() async {
    final SharedPreferences? prefs = _prefs;
    if (prefs == null) return;
    for (final MapEntry<String, int> e in _counts.entries) {
      await prefs.setInt('hajj_counter_${e.key}', e.value);
    }
    await prefs.setString('hajj_counter_selected', _selected);
    await prefs.setInt('hajj_counter_jamarat_target', _jamaratTarget);
  }

  Future<void> _vibrate({required bool goal}) async {
    try {
      final bool? vibrated = await _nativeChannel.invokeMethod<bool>(
        'tasbihVibrate',
        <String, bool>{'goal': goal},
      );
      if (vibrated == true) return;
    } on MissingPluginException {
      // نسخة أقدم من القناة الأصلية: أقوى اهتزاز متاح في Flutter.
    } on PlatformException {
      // لو رفض الجهاز الاهتزاز الأصلي لا نعطل العد.
    }
    await HapticFeedback.vibrate();
    await HapticFeedback.heavyImpact();
  }

  void _increment() {
    if (_count >= _target) {
      unawaited(_vibrate(goal: true));
      return;
    }
    setState(() => _counts[_selected] = _count + 1);
    unawaited(_save());
    unawaited(_vibrate(goal: _count >= _target));
  }

  void _decrement() {
    if (_count <= 0) return;
    setState(() => _counts[_selected] = _count - 1);
    unawaited(_save());
    unawaited(HapticFeedback.mediumImpact());
  }

  Future<void> _reset(bool ar) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(ar ? 'تصفير العداد؟' : 'Reset counter?'),
        content: Text(
          ar
              ? 'سيبدأ هذا العداد من صفر، وباقي العدادات محفوظة كما هي.'
              : 'This counter will restart from zero. Other counters stay saved.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(ar ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(ar ? 'تصفير' : 'Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _counts[_selected] = 0);
    unawaited(_save());
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final bool ar = strings.isArabic;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final _Palette palette = _Palette(dark);
    final Color color = _sectionColors['counters']!;

    final List<_CounterData> counters = <_CounterData>[
      _CounterData(
        id: 'tawaf',
        title: ar ? 'الطواف' : 'Tawaf',
        subtitle: ar ? 'سبعة أشواط حول الكعبة' : 'Seven circuits around the Kaaba',
        icon: Icons.autorenew_rounded,
      ),
      _CounterData(
        id: 'sai',
        title: ar ? 'السعي' : 'Sa\'i',
        subtitle: ar
            ? 'سبعة أشواط بين الصفا والمروة'
            : 'Seven laps between Safa and Marwah',
        icon: Icons.swap_horiz_rounded,
      ),
      _CounterData(
        id: 'jamarat',
        title: ar ? 'رمي الجمرات' : 'Stoning the Jamarat',
        subtitle: ar
            ? 'سبع حصيات لكل جمرة'
            : 'Seven pebbles for each Jamrah',
        icon: Icons.grain_rounded,
      ),
    ];

    final bool complete = _count >= _target;

    return Scaffold(
      backgroundColor: palette.bg,
      appBar: AppBar(
        backgroundColor: palette.bg,
        foregroundColor: palette.title,
        elevation: 0,
        title: Text(
          ar ? 'عدادات المناسك' : 'Ritual counters',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: <Widget>[
                for (final _CounterData c in counters) ...<Widget>[
                  Material(
                    color: palette.card,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        setState(() => _selected = c.id);
                        unawaited(_save());
                        unawaited(_saveLast(
                          'counters',
                          '',
                          'عدادات المناسك — ${c.title}',
                        ));
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _selected == c.id
                                ? AppColors.gold
                                : color.withValues(alpha: 0.5),
                            width: _selected == c.id ? 2.4 : 1.3,
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                c.icon,
                                color: Colors.white,
                                size: 25,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    c.title,
                                    style: TextStyle(
                                      color: palette.title,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    c.subtitle,
                                    style: TextStyle(
                                      color: palette.muted,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${_arabicNumber(_counts[c.id] ?? 0, ar)} / '
                              '${_arabicNumber(c.id == 'jamarat' ? _jamaratTarget : 7, ar)}',
                              style: TextStyle(
                                color: palette.accentFor(color),
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (_selected == 'jamarat') ...<Widget>[
                  const SizedBox(height: 2),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: ChoiceChip(
                          label: Text(
                            ar ? 'جمرة واحدة (٧)' : 'One Jamrah (7)',
                          ),
                          selected: _jamaratTarget == 7,
                          onSelected: (_) {
                            setState(() => _jamaratTarget = 7);
                            unawaited(_save());
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ChoiceChip(
                          label: Text(
                            ar
                                ? 'اليوم كاملًا (٢١)'
                                : 'Full day (21)',
                          ),
                          selected: _jamaratTarget == 21,
                          onSelected: (_) {
                            setState(() => _jamaratTarget = 21);
                            unawaited(_save());
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    ar
                        ? 'يوم النحر: جمرة العقبة وحدها بسبع حصيات. أيام التشريق: الصغرى ثم الوسطى ثم العقبة، كل واحدة بسبع، والمجموع إحدى وعشرون حصاة في اليوم.'
                        : 'On the Day of Sacrifice, Jamrat al-Aqabah alone takes seven pebbles. On the Tashreeq days: the small, middle, then Aqabah, seven each, twenty-one in the day.',
                    style: TextStyle(color: palette.muted, fontSize: 14),
                  ),
                ],
                const SizedBox(height: 22),
                Center(
                  child: GestureDetector(
                    onTap: _increment,
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        SizedBox(
                          width: 250,
                          height: 250,
                          child: CircularProgressIndicator(
                            value: _target == 0 ? 0 : _count / _target,
                            strokeWidth: 12,
                            color: complete ? AppColors.gold : color,
                            backgroundColor:
                                color.withValues(alpha: 0.18),
                          ),
                        ),
                        Container(
                          width: 218,
                          height: 218,
                          decoration: BoxDecoration(
                            color: palette.card,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: complete ? AppColors.gold : color,
                              width: 2.4,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Text(
                                _arabicNumber(_count, ar),
                                style: TextStyle(
                                  color: palette.title,
                                  fontSize: 76,
                                  fontWeight: FontWeight.bold,
                                  height: 1,
                                ),
                              ),
                              Text(
                                ar
                                    ? 'من ${_arabicNumber(_target, ar)}'
                                    : 'of $_target',
                                style: TextStyle(
                                  color: palette.muted,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                complete
                                    ? (ar
                                        ? 'تم بحمد الله'
                                        : 'Completed, praise be to Allah')
                                    : (ar
                                        ? 'اضغط للعد'
                                        : 'Tap to count'),
                                style: TextStyle(
                                  color: palette.accentFor(color),
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _decrement,
                        icon: const Icon(Icons.remove_rounded),
                        label: Text(ar ? 'إنقاص واحد' : 'Minus one'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => unawaited(_reset(ar)),
                        icon: const Icon(Icons.restart_alt_rounded),
                        label: Text(ar ? 'تصفير العداد' : 'Reset counter'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  ar
                      ? 'كل عداد محفوظ لوحده، فلو خرجت من الصفحة أو قفلت التطبيق ورجعت هتلاقي عددك زي ما هو.'
                      : 'Each counter is saved separately, so your count remains when you return.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: palette.muted, fontSize: 14),
                ),
              ],
            ),
    );
  }
}
