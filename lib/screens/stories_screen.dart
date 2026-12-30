import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_strings.dart';
import '../services/adhkar_share_service.dart';
import '../theme/app_colors.dart';

/// قسم «قصص وعبر القرآن والسنة»: قصص الأنبياء والمرسلين،
/// والصحابة والتابعون والصالحون، والقصص القرآني الشريف.
/// المحتوى مدمج في التطبيق من مصادر موثقة في
/// assets/stories/STORIES_SOURCE.md، ونص الآيات حرفي من
/// مصحف التطبيق المعتمد (Tanzil Uthmani).

class StoryVerse {
  const StoryVerse({required this.ref, required this.text});

  final String ref;
  final String text;
}

class StoryQuranPart {
  const StoryQuranPart({
    required this.heading,
    required this.verses,
    required this.note,
  });

  final String heading;
  final List<StoryVerse> verses;
  final String note;
}

class StoryHadith {
  const StoryHadith({required this.text, required this.source});

  final String text;
  final String source;
}

class StoryItem {
  const StoryItem({
    required this.id,
    required this.name,
    required this.title,
    required this.summary,
    required this.surahs,
    required this.intro,
    required this.sources,
    required this.quick,
    required this.quran,
    required this.story,
    required this.hadith,
    required this.lessons,
    required this.warnings,
  });

  final String id;
  final String name;
  final String title;
  final String summary;
  final String surahs;
  final String intro;
  final List<String> sources;
  final List<List<String>> quick;
  final List<StoryQuranPart> quran;
  final List<String> story;
  final List<StoryHadith> hadith;
  final List<String> lessons;
  final List<String> warnings;
}

class StoryCategory {
  const StoryCategory({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.heading,
    required this.color,
    required this.icon,
    required this.stories,
  });

  final String id;
  final String title;
  final String subtitle;
  final String heading;
  final Color color;
  final IconData icon;
  final List<StoryItem> stories;
}

abstract final class StoriesData {
  static List<StoryCategory>? _cache;

  static Future<List<StoryCategory>> load() async {
    final List<StoryCategory>? cached = _cache;
    if (cached != null) return cached;
    final String raw =
        await rootBundle.loadString('assets/stories/stories.json');
    final Map<String, dynamic> json =
        jsonDecode(raw) as Map<String, dynamic>;
    const Map<String, IconData> icons = <String, IconData>{
      'prophets': Icons.auto_stories_rounded,
      'companions': Icons.groups_rounded,
      'quranic': Icons.menu_book_rounded,
    };
    final List<StoryCategory> categories = <StoryCategory>[
      for (final dynamic c in json['categories'] as List<dynamic>)
        StoryCategory(
          id: (c as Map<String, dynamic>)['id'] as String,
          title: c['title'] as String,
          subtitle: c['subtitle'] as String? ?? '',
          heading: c['heading'] as String? ?? '',
          color: Color(c['color'] as int),
          icon: icons[c['id'] as String] ?? Icons.auto_stories_rounded,
          stories: <StoryItem>[
            for (final dynamic s in c['stories'] as List<dynamic>)
              _story(s as Map<String, dynamic>),
          ],
        ),
    ];
    _cache = categories;
    return categories;
  }

  static StoryItem _story(Map<String, dynamic> s) {
    List<String> strings(String key) => <String>[
          for (final dynamic v in (s[key] as List<dynamic>? ?? <dynamic>[]))
            v as String,
        ];
    return StoryItem(
      id: s['id'] as String,
      name: s['name'] as String,
      title: s['title'] as String? ?? '',
      summary: s['summary'] as String? ?? '',
      surahs: s['surahs'] as String? ?? '',
      intro: s['intro'] as String? ?? '',
      sources: strings('sources'),
      quick: <List<String>>[
        for (final dynamic row in (s['quick'] as List<dynamic>? ?? <dynamic>[]))
          <String>[for (final dynamic v in row as List<dynamic>) v as String],
      ],
      quran: <StoryQuranPart>[
        for (final dynamic p in (s['quran'] as List<dynamic>? ?? <dynamic>[]))
          StoryQuranPart(
            heading: (p as Map<String, dynamic>)['heading'] as String? ?? '',
            verses: <StoryVerse>[
              for (final dynamic v
                  in (p['verses'] as List<dynamic>? ?? <dynamic>[]))
                StoryVerse(
                  ref: (v as Map<String, dynamic>)['ref'] as String? ?? '',
                  text: v['text'] as String? ?? '',
                ),
            ],
            note: p['note'] as String? ?? '',
          ),
      ],
      story: strings('story'),
      hadith: <StoryHadith>[
        for (final dynamic h in (s['hadith'] as List<dynamic>? ?? <dynamic>[]))
          StoryHadith(
            text: (h as Map<String, dynamic>)['text'] as String? ?? '',
            source: h['source'] as String? ?? '',
          ),
      ],
      lessons: strings('lessons'),
      warnings: strings('warnings'),
    );
  }
}

String storyNumber(int value, bool ar) {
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

String _normalize(String text) {
  return text
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
      .replaceAll(RegExp(r'[إأآ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll('ذ', 'ز')
      .trim();
}

Future<void> _saveLast(String categoryId, StoryItem story) async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  await prefs.setString('stories_last_category', categoryId);
  await prefs.setString('stories_last_story', story.id);
  await prefs.setString('stories_last_title', story.name);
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

  /// لوحة ألوان من مظهر قراءة مختار، زي مظاهر المكتبة الأربعة.
  factory _Palette.appearance(_StoryAppearance appearance) {
    return _Palette._(
      dark: appearance.background.computeLuminance() < 0.5,
      bg: appearance.background,
      card: appearance.bar,
      title: appearance.ink,
      body: appearance.ink,
      muted: appearance.ink.withValues(alpha: 0.78),
    );
  }

  final bool dark;
  final Color bg;
  final Color card;
  final Color title;
  final Color body;
  final Color muted;

  /// لون القسم مضبوطًا ليُقرأ بوضوح على خلفية البطاقة
  /// في الوضعين الفاتح والغامق.
  Color accentFor(Color color) {
    return dark
        ? Color.lerp(color, Colors.white, 0.52)!
        : Color.lerp(color, Colors.black, 0.14)!;
  }
}

/// مظهر قراءة واحد من أربعة زي المكتبة: دافئ، خافت
/// (الافتراضي)، أخضر هادئ، وكريمي.
class _StoryAppearance {
  const _StoryAppearance({
    required this.nameAr,
    required this.nameEn,
    required this.background,
    required this.ink,
    required this.bar,
  });

  final String nameAr;
  final String nameEn;
  final Color background;
  final Color ink;
  final Color bar;

  static const List<_StoryAppearance> all = <_StoryAppearance>[
    _StoryAppearance(
      nameAr: 'دافئ',
      nameEn: 'Warm',
      background: Color(0xFFF1DFBA),
      ink: Color(0xFF33291A),
      bar: Color(0xFFE7D5AC),
    ),
    _StoryAppearance(
      nameAr: 'خافت',
      nameEn: 'Dim',
      background: Color(0xFF182420),
      ink: Color(0xFFD9CFB8),
      bar: Color(0xFF22332C),
    ),
    _StoryAppearance(
      nameAr: 'أخضر هادئ',
      nameEn: 'Sage',
      background: Color(0xFFCFE3C2),
      ink: AppColors.deepGreen,
      bar: Color(0xFFB9D2A6),
    ),
    _StoryAppearance(
      nameAr: 'كريمي',
      nameEn: 'Cream',
      background: Color(0xFFE6DBC7),
      ink: Color(0xFF132A24),
      bar: Color(0xFFF7F0E2),
    ),
  ];

  /// الافتراضي هو الخافت، زي المكتبة.
  static const int defaultIndex = 1;
}

Widget _searchField({
  required bool ar,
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

/// الصفحة الرئيسية لقسم القصص.
class StoriesScreen extends StatefulWidget {
  const StoriesScreen({
    super.key,
    this.initialCategoryId,
    this.initialStoryId,
    this.resumeLast = false,
  });

  final String? initialCategoryId;
  final String? initialStoryId;
  final bool resumeLast;

  @override
  State<StoriesScreen> createState() => _StoriesScreenState();
}

class _StoriesScreenState extends State<StoriesScreen> {
  List<StoryCategory> _categories = <StoryCategory>[];
  String _query = '';
  String? _lastCategoryId;
  String? _lastStoryId;
  String? _lastTitle;
  bool _openedInitial = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final List<StoryCategory> categories = await StoriesData.load();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _categories = categories;
      _lastCategoryId = prefs.getString('stories_last_category');
      _lastStoryId = prefs.getString('stories_last_story');
      _lastTitle = prefs.getString('stories_last_title');
    });
    if (_openedInitial) return;
    _openedInitial = true;
    if (widget.resumeLast && _lastStoryId != null) {
      unawaited(_resume());
    } else if (widget.initialStoryId != null) {
      for (final StoryCategory category in categories) {
        for (int i = 0; i < category.stories.length; i++) {
          if (category.stories[i].id == widget.initialStoryId) {
            unawaited(_openStory(category, i));
            return;
          }
        }
      }
    } else if (widget.initialCategoryId != null) {
      for (final StoryCategory category in categories) {
        if (category.id == widget.initialCategoryId) {
          unawaited(_openCategory(category));
          return;
        }
      }
    }
  }

  Future<void> _refreshLast() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _lastCategoryId = prefs.getString('stories_last_category');
      _lastStoryId = prefs.getString('stories_last_story');
      _lastTitle = prefs.getString('stories_last_title');
    });
  }

  Future<void> _resume() async {
    for (final StoryCategory category in _categories) {
      if (category.id != _lastCategoryId) continue;
      for (int i = 0; i < category.stories.length; i++) {
        if (category.stories[i].id == _lastStoryId) {
          await _openStory(category, i);
          return;
        }
      }
    }
  }

  Future<void> _openCategory(StoryCategory category) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StoryCategoryScreen(category: category),
      ),
    );
    unawaited(_refreshLast());
  }

  Future<void> _openStory(StoryCategory category, int index) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StoryReaderScreen(
          category: category,
          index: index,
        ),
      ),
    );
    unawaited(_refreshLast());
  }

  @override
  Widget build(BuildContext context) {
    final bool ar = AppStrings.of(context).isArabic;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final _Palette palette = _Palette(dark);
    final String q = _normalize(_query);
    final List<(StoryCategory, int)> hits = <(StoryCategory, int)>[];
    if (q.length >= 2) {
      for (final StoryCategory category in _categories) {
        for (int i = 0; i < category.stories.length; i++) {
          final StoryItem story = category.stories[i];
          if (_normalize(story.name).contains(q) ||
              _normalize(story.title).contains(q) ||
              _normalize(story.summary).contains(q)) {
            hits.add((category, i));
          }
        }
      }
    }

    return Scaffold(
      backgroundColor: palette.bg,
      appBar: AppBar(
        backgroundColor: palette.bg,
        foregroundColor: palette.title,
        elevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.auto_stories_rounded,
              color: Color(0xFF8A6D3B),
              size: 23,
            ),
            const SizedBox(width: 7),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  ar ? 'قصص وعبر القرآن والسنة' : 'Stories of Qur’an & Sunnah',
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            ),
          ],
        ),
      ),
      body: _categories.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
              children: <Widget>[
                _searchField(
                  ar: ar,
                  dark: dark,
                  hint: ar ? 'ابحث عن قصة أو نبي أو صحابي' : 'Search a story',
                  onChanged: (String v) => setState(() => _query = v),
                ),
                if (hits.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  for (final (StoryCategory category, int index) in hits)
                    _StoryCard(
                      category: category,
                      index: index,
                      ar: ar,
                      palette: palette,
                      isLast: category.id == _lastCategoryId &&
                          category.stories[index].id == _lastStoryId,
                      onTap: () => unawaited(_openStory(category, index)),
                    ),
                ],
                if (_lastTitle != null && _lastStoryId != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                                    ? 'استئناف آخر قراءة'
                                    : 'Resume last reading',
                                style: TextStyle(
                                  color: palette.title,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _lastTitle!,
                                style: TextStyle(color: palette.body, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            visualDensity: VisualDensity.compact,
                            textStyle: const TextStyle(fontSize: 14),
                          ),
                          onPressed: () => unawaited(_resume()),
                          icon: const Icon(Icons.play_arrow_rounded, size: 18),
                          label: Text(ar ? 'استئناف' : 'Resume'),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  ar ? 'أقسام القصص' : 'Story sections',
                  style: TextStyle(
                    color: palette.title,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                for (final StoryCategory category in _categories)
                  Container(
                    height: 96,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: palette.card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: category.color, width: 1.4),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      leading: CircleAvatar(
                        radius: 26,
                        backgroundColor: category.color,
                        child: Icon(category.icon, color: Colors.white),
                      ),
                      title: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          category.title,
                          style: TextStyle(
                            color: palette.title,
                            fontSize: 17.5,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                      subtitle: Text(
                        '${category.subtitle} '
                        '(${storyNumber(category.stories.length, ar)})',
                        style: TextStyle(
                          color: palette.body,
                          fontSize: 13.5,
                          height: 1.35,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Icon(
                        Icons.arrow_forward_ios_rounded,
                        color: palette.title,
                      ),
                      onTap: () => unawaited(_openCategory(category)),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// بطاقة قصة مرقمة في قائمة قسم.
class _StoryCard extends StatelessWidget {
  const _StoryCard({
    required this.category,
    required this.index,
    required this.ar,
    required this.palette,
    required this.isLast,
    required this.onTap,
  });

  final StoryCategory category;
  final int index;
  final bool ar;
  final _Palette palette;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final StoryItem story = category.stories[index];
    return Container(
      height: 220,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isLast ? AppColors.gold : category.color.withValues(alpha: 0.55),
          width: isLast ? 2.4 : 1.1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              CircleAvatar(
                radius: 20,
                backgroundColor: isLast ? Colors.amber : category.color,
                child: Text(
                  storyNumber(index + 1, ar),
                  style: TextStyle(
                    color: isLast ? Colors.black : Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            story.name,
                            style: TextStyle(
                              color: palette.title,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              height: 1.3,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isLast)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              ar ? 'آخر قراءة' : 'Last read',
                              style: const TextStyle(
                                color: Colors.black,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (story.title.isNotEmpty)
                      Text(
                        story.title,
                        style: TextStyle(
                          color: palette.accentFor(category.color),
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    if (story.summary.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        story.summary,
                        style: TextStyle(
                          color: palette.body,
                          fontSize: 14.5,
                          height: 1.45,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (story.surahs.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        '${ar ? 'في القرآن' : 'In the Qur’an'}: ${story.surahs}',
                        style: TextStyle(color: palette.muted, fontSize: 12.5),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, color: palette.title),
            ],
          ),
        ),
      ),
    );
  }
}

/// صفحة قسم قصص واحد: بحث واستئناف وقائمة مرقمة.
class StoryCategoryScreen extends StatefulWidget {
  const StoryCategoryScreen({super.key, required this.category});

  final StoryCategory category;

  @override
  State<StoryCategoryScreen> createState() => _StoryCategoryScreenState();
}

class _StoryCategoryScreenState extends State<StoryCategoryScreen> {
  String _query = '';
  String? _lastStoryId;

  @override
  void initState() {
    super.initState();
    unawaited(_loadLast());
  }

  Future<void> _loadLast() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _lastStoryId = prefs.getString('stories_last_category') ==
              widget.category.id
          ? prefs.getString('stories_last_story')
          : null;
    });
  }

  Future<void> _open(int index) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            StoryReaderScreen(category: widget.category, index: index),
      ),
    );
    unawaited(_loadLast());
  }

  @override
  Widget build(BuildContext context) {
    final bool ar = AppStrings.of(context).isArabic;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final _Palette palette = _Palette(dark);
    final StoryCategory category = widget.category;
    final String q = _normalize(_query);
    final List<int> indexes = <int>[
      for (int i = 0; i < category.stories.length; i++)
        if (q.length < 2 ||
            _normalize(category.stories[i].name).contains(q) ||
            _normalize(category.stories[i].title).contains(q) ||
            _normalize(category.stories[i].summary).contains(q))
          i,
    ];
    int? lastIndex;
    for (int i = 0; i < category.stories.length; i++) {
      if (category.stories[i].id == _lastStoryId) lastIndex = i;
    }

    return Scaffold(
      backgroundColor: palette.bg,
      appBar: AppBar(
        backgroundColor: palette.bg,
        foregroundColor: palette.title,
        elevation: 0,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            category.title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            maxLines: 1,
            softWrap: false,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
        children: <Widget>[
          _searchField(
            ar: ar,
            dark: dark,
            hint: ar
              ? (category.id == 'companions'
                  ? 'ابحث في سير الصحابة والعلماء والصالحين'
                  : 'ابحث في ${category.title}')
              : 'Search',
            onChanged: (String v) => setState(() => _query = v),
          ),
          if (lastIndex != null) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                          ar ? 'استئناف آخر قراءة' : 'Resume last reading',
                          style: TextStyle(
                            color: palette.title,
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          category.stories[lastIndex].name,
                          style: TextStyle(color: palette.body, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      visualDensity: VisualDensity.compact,
                      textStyle: const TextStyle(fontSize: 14),
                    ),
                    onPressed: () => unawaited(_open(lastIndex!)),
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: Text(ar ? 'استئناف' : 'Resume'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              '${category.heading} '
              '(${storyNumber(category.stories.length, ar)})',
              style: TextStyle(
                color: palette.title,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              softWrap: false,
            ),
          ),
          const SizedBox(height: 10),
          for (final int index in indexes)
            _StoryCard(
              category: category,
              index: index,
              ar: ar,
              palette: palette,
              isLast: category.stories[index].id == _lastStoryId,
              onTap: () => unawaited(_open(index)),
            ),
        ],
      ),
    );
  }
}

/// حرفا T متداخلان لحجم الخط، زي قسم الأحاديث.
class _OverlappingTtIcon extends StatelessWidget {
  const _OverlappingTtIcon({required this.color});

  /// لون الحرفين من لوحة المظهر الحالي عشان يبانوا بوضوح
  /// على الخلفية الفاتحة والغامقة وكل مظاهر القراءة.
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30,
      height: 26,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          PositionedDirectional(
            start: 0,
            top: 0,
            child: Text(
              'T',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 14,
                height: 1,
              ),
            ),
          ),
          PositionedDirectional(
            end: 0,
            bottom: 0,
            child: Text(
              'T',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 22,
                height: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// صفحة قصة واحدة بهيدر ثابت وحفظ ونسخ ومشاركة وحجم خط.
class StoryReaderScreen extends StatefulWidget {
  const StoryReaderScreen({
    super.key,
    required this.category,
    required this.index,
  });

  final StoryCategory category;
  final int index;

  @override
  State<StoryReaderScreen> createState() => _StoryReaderScreenState();
}

class _StoryReaderScreenState extends State<StoryReaderScreen> {
  double _fontSize = 17;
  bool _favorite = false;
  int _appearance = _StoryAppearance.defaultIndex;

  StoryItem get _story => widget.category.stories[widget.index];

  @override
  void initState() {
    super.initState();
    unawaited(_saveLast(widget.category.id, _story));
    unawaited(_loadPrefs());
  }

  Future<void> _loadPrefs() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _fontSize = prefs.getDouble('stories_font_size') ?? 17;
      _appearance = (prefs.getInt('library_reader_appearance') ??
              _StoryAppearance.defaultIndex)
          .clamp(0, _StoryAppearance.all.length - 1);
      _favorite =
          (prefs.getStringList('stories_favorites') ?? <String>[])
              .contains('${widget.category.id}/${_story.id}');
    });
  }

  Future<void> _toggleFavorite() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> favorites =
        prefs.getStringList('stories_favorites') ?? <String>[];
    final String key = '${widget.category.id}/${_story.id}';
    if (favorites.contains(key)) {
      favorites.remove(key);
    } else {
      favorites.add(key);
    }
    await prefs.setStringList('stories_favorites', favorites);
    if (!mounted) return;
    setState(() => _favorite = favorites.contains(key));
  }

  String _fullText(bool ar) {
    final StoryItem story = _story;
    final StringBuffer buffer = StringBuffer()
      ..writeln(story.name)
      ..writeln(story.title)
      ..writeln()
      ..writeln(story.intro)
      ..writeln();
    for (final String paragraph in story.story) {
      buffer
        ..writeln(paragraph)
        ..writeln();
    }
    if (story.lessons.isNotEmpty) {
      buffer.writeln(ar ? 'الفوائد والدروس:' : 'Lessons:');
      for (final String lesson in story.lessons) {
        buffer.writeln('- $lesson');
      }
      buffer.writeln();
    }
    buffer.writeln(
      '${ar ? 'المصادر' : 'Sources'}: ${story.sources.join('، ')}',
    );
    buffer.write(ar ? 'من تطبيق رفيق الدرب' : 'From Rafiq Al Darb');
    return buffer.toString();
  }

  /// مظاهر القراءة الأربعة زي المكتبة، والاختيار محفوظ.
  void _appearanceSheet(bool ar) {
    showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheet) {
            final _StoryAppearance current =
                _StoryAppearance.all[_appearance];
            return Container(
              color: current.background,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              ar ? 'المظاهر' : 'Appearance',
                              style: TextStyle(
                                color: current.ink,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: ar ? 'إغلاق' : 'Close',
                            icon: Icon(
                              Icons.close_rounded,
                              color: current.ink,
                              size: 26,
                            ),
                            onPressed: () =>
                                Navigator.of(sheetContext).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: <Widget>[
                          for (int i = 0;
                              i < _StoryAppearance.all.length;
                              i++)
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                InkWell(
                                  onTap: () async {
                                    setState(() => _appearance = i);
                                    setSheet(() {});
                                    final SharedPreferences prefs =
                                        await SharedPreferences
                                            .getInstance();
                                    await prefs.setInt(
                                      'library_reader_appearance',
                                      i,
                                    );
                                  },
                                  customBorder: const CircleBorder(),
                                  child: Container(
                                    width: 58,
                                    height: 58,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _StoryAppearance
                                          .all[i].background,
                                      border: Border.all(
                                        color: _appearance == i
                                            ? AppColors.gold
                                            : current.ink
                                                .withValues(alpha: 0.35),
                                        width: _appearance == i ? 3.5 : 1.2,
                                      ),
                                    ),
                                    child: _appearance == i
                                        ? Icon(
                                            Icons.check_rounded,
                                            color: _StoryAppearance
                                                .all[i].ink,
                                            size: 26,
                                          )
                                        : null,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  ar
                                      ? _StoryAppearance.all[i].nameAr
                                      : _StoryAppearance.all[i].nameEn,
                                  style: TextStyle(
                                    color: current.ink,
                                    fontSize: 14,
                                    fontWeight: _appearance == i
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _fontSheet(bool ar, _Palette palette) async {
    final double original = _fontSize;
    double value = _fontSize;
    final bool? approved = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: palette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheetState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    ar ? 'حجم خط القصة' : 'Story font size',
                    style: TextStyle(
                      color: palette.title,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    ar
                        ? 'إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ'
                        : 'Actions are but by intentions',
                    style: TextStyle(color: palette.body, fontSize: value),
                  ),
                  Slider(
                    value: value,
                    min: 14,
                    max: 27,
                    divisions: 13,
                    label: storyNumber(value.round(), ar),
                    onChanged: (double v) {
                      setSheetState(() => value = v);
                      setState(() => _fontSize = v);
                    },
                  ),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () =>
                              Navigator.of(sheetContext).pop(false),
                          child: Text(ar ? 'إلغاء' : 'Cancel'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () =>
                              Navigator.of(sheetContext).pop(true),
                          child: Text(ar ? 'موافق' : 'OK'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    if (!mounted) return;
    if (approved == true) {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('stories_font_size', _fontSize);
    } else {
      setState(() => _fontSize = original);
    }
  }

  Widget _sectionTitle(String text, _Palette palette) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          color: palette.accentFor(widget.category.color),
          fontSize: _fontSize + 3,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _paragraph(String text, _Palette palette) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: TextStyle(
          color: palette.body,
          fontSize: _fontSize,
          height: 1.75,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool ar = AppStrings.of(context).isArabic;
    final _Palette palette =
        _Palette.appearance(_StoryAppearance.all[_appearance]);
    final StoryItem story = _story;
    final Color accent = palette.accentFor(widget.category.color);

    return Scaffold(
      backgroundColor: palette.bg,
      appBar: AppBar(
        backgroundColor: palette.bg,
        foregroundColor: palette.title,
        elevation: 0,
        toolbarHeight: 64,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                story.name,
                style: TextStyle(
                  color: palette.title,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                softWrap: false,
              ),
            ),
            if (story.title.isNotEmpty)
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  story.title,
                  style: TextStyle(
                    color: accent,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.all(6),
            constraints:
                const BoxConstraints(minWidth: 36, minHeight: 36),
            tooltip: ar ? 'حفظ' : 'Save',
            icon: Icon(
              _favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: _favorite ? Colors.red : palette.title,
            ),
            onPressed: () => unawaited(_toggleFavorite()),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.all(6),
            constraints:
                const BoxConstraints(minWidth: 36, minHeight: 36),
            tooltip: ar ? 'نسخ' : 'Copy',
            icon: Icon(Icons.copy_rounded, color: palette.title),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: _fullText(ar)));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(ar ? 'اتنسخت القصة' : 'Story copied')),
              );
            },
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.all(6),
            constraints:
                const BoxConstraints(minWidth: 36, minHeight: 36),
            tooltip: ar ? 'مشاركة' : 'Share',
            icon: Icon(Icons.share_rounded, color: palette.title),
            onPressed: () =>
                unawaited(const AdhkarShareService().shareText(_fullText(ar))),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.all(6),
            constraints:
                const BoxConstraints(minWidth: 36, minHeight: 36),
            tooltip: ar ? 'المظاهر' : 'Appearance',
            icon: Icon(Icons.palette_rounded, color: palette.title),
            onPressed: () => _appearanceSheet(ar),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.all(6),
            constraints:
                const BoxConstraints(minWidth: 36, minHeight: 36),
            tooltip: ar ? 'حجم الخط' : 'Font size',
            icon: _OverlappingTtIcon(color: palette.title),
            onPressed: () => unawaited(_fontSheet(ar, palette)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: <Widget>[
          Text(
            '${storyNumber(widget.index + 1, ar)} - ${story.name}',
            style: TextStyle(
              color: palette.title,
              fontSize: _fontSize + 7,
              fontWeight: FontWeight.bold,
              height: 1.35,
            ),
          ),
          if (story.title.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              story.title,
              style: TextStyle(
                color: accent,
                fontSize: _fontSize + 1,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 10),
          _paragraph(story.intro, palette),
          if (story.sources.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: palette.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.gold),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    ar ? 'مصادر القصة' : 'Story sources',
                    style: TextStyle(
                      color: palette.title,
                      fontWeight: FontWeight.bold,
                      fontSize: _fontSize,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final String source in story.sources)
                    Text(
                      '- $source',
                      style: TextStyle(
                        color: palette.body,
                        fontSize: _fontSize - 1,
                        height: 1.6,
                      ),
                    ),
                ],
              ),
            ),
          if (story.quick.isNotEmpty) ...<Widget>[
            _sectionTitle(ar ? 'بطاقة سريعة' : 'Quick card', palette),
            Container(
              decoration: BoxDecoration(
                color: palette.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: accent.withValues(alpha: 0.6)),
              ),
              child: Column(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: widget.category.color,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(13),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          flex: 2,
                          child: Text(
                            ar ? 'البند' : 'Item',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 5,
                          child: Text(
                            ar ? 'التفصيل' : 'Detail',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (int i = 0; i < story.quick.length; i++)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        border: i == 0
                            ? null
                            : Border(
                                top: BorderSide(
                                  color: accent.withValues(alpha: 0.25),
                                ),
                              ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            flex: 2,
                            child: Text(
                              story.quick[i].first,
                              style: TextStyle(
                                color: palette.title,
                                fontWeight: FontWeight.bold,
                                fontSize: _fontSize - 1,
                                height: 1.5,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 5,
                            child: Text(
                              story.quick[i].length > 1
                                  ? story.quick[i][1]
                                  : '',
                              style: TextStyle(
                                color: palette.body,
                                fontSize: _fontSize - 1,
                                height: 1.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (story.quran.isNotEmpty) ...<Widget>[
            _sectionTitle(
              ar ? 'أولًا: في القرآن الكريم' : 'First: In the Qur’an',
              palette,
            ),
            for (final StoryQuranPart part in story.quran) ...<Widget>[
              Text(
                part.heading,
                style: TextStyle(
                  color: palette.title,
                  fontSize: _fontSize + 1,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              for (final StoryVerse verse in part.verses)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: palette.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.gold),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '(${verse.text})',
                        style: TextStyle(
                          color: palette.title,
                          fontSize: _fontSize + 2,
                          height: 1.9,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: Text(
                          '(${verse.ref})',
                          style: TextStyle(
                            color: accent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (part.note.isNotEmpty) _paragraph(part.note, palette),
            ],
          ],
          if (story.story.isNotEmpty) ...<Widget>[
            _sectionTitle(
              ar ? 'ثانيًا: القصة بالتفصيل' : 'Second: The story in detail',
              palette,
            ),
            for (final String paragraph in story.story)
              _paragraph(paragraph, palette),
          ],
          if (story.hadith.isNotEmpty) ...<Widget>[
            _sectionTitle(
              ar
                  ? 'ثالثًا: الأحاديث والآثار الثابتة'
                  : 'Third: Authentic hadiths',
              palette,
            ),
            for (final StoryHadith hadith in story.hadith)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: palette.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: accent.withValues(alpha: 0.55)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      hadith.text,
                      style: TextStyle(
                        color: palette.body,
                        fontSize: _fontSize,
                        height: 1.75,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text(
                        hadith.source,
                        style: TextStyle(
                          color: accent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (story.lessons.isNotEmpty) ...<Widget>[
            _sectionTitle(
              ar ? 'رابعًا: الفوائد والدروس' : 'Fourth: Lessons',
              palette,
            ),
            for (int i = 0; i < story.lessons.length; i++)
              _paragraph(
                '${storyNumber(i + 1, ar)}- ${story.lessons[i]}',
                palette,
              ),
          ],
          if (story.warnings.isNotEmpty) ...<Widget>[
            _sectionTitle(
              ar
                  ? 'خامسًا: تنبيهات ما لا يثبت'
                  : 'Fifth: What is not established',
              palette,
            ),
            for (final String warning in story.warnings)
              _paragraph('- $warning', palette),
          ],
        ],
      ),
    );
  }
}
