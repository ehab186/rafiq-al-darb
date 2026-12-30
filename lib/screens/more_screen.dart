import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../screens/about_screen.dart';
import '../screens/allah_names_screen.dart';
import '../screens/adhkar/adhkar_home_screen.dart';
import '../screens/hajj_umrah_screen.dart';
import '../screens/hijri_calendar_screen.dart';
import '../screens/library_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/qibla_screen.dart';
import '../screens/quran/quran_reader_screen.dart';
import '../screens/ramadan_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/stories_screen.dart';
import '../services/adhkar_share_service.dart';
import '../widgets/app_bottom_bar.dart';

/// صفحة «المزيد»: قائمة مجمعة بشكل مختلف عن بطاقات الرئيسية المربعة،
/// فيها الأقسام الإسلامية الأخرى ثم الإعدادات والحساب وعن التطبيق،
/// وبحث يوصل لأي قسم أو إعداد بسرعة. الشريط السفلي ثابت والمزيد
/// مفعّل فيه بعلامة ذهبية.
class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreItem {
  const _MoreItem({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.onTap,
    this.glyph,
  });

  final String title;
  final String description;
  final IconData icon;

  /// لون ثابت للقسم، يعرفه المستخدم من لونه.
  final Color color;
  final VoidCallback onTap;

  /// كلمة تُرسم داخل الدائرة بدل الأيقونة (أسماء الله الحسنى).
  final String? glyph;
}

class _MoreScreenState extends State<MoreScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _push(Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => screen,
      ),
    );
  }

  void _handleNavigationTap(int index) {
    if (index == 0) {
      Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
    } else if (index == 1) {
      _push(const QuranReaderScreen());
    } else if (index == 2) {
      _push(const AdhkarHomeScreen());
    } else if (index == 3) {
      _push(const QiblaScreen());
    }
    // 4: المزيد، إحنا فيه أصلًا.
  }

  /// تطبيع البحث: تشكيل وهمزات وتاء مربوطة وذال/زاي، زي المايك.
  String _normalize(String text) {
    String t = text.toLowerCase();
    t = t.replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '');
    t = t
        .replaceAll('إ', 'ا')
        .replaceAll('أ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('ذ', 'ز');
    return t.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  bool _matches(_MoreItem item) {
    final String q = _normalize(_query);
    if (q.isEmpty) return true;
    return _normalize(item.title).contains(q) ||
        _normalize(item.description).contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final bool isArabic = strings.isArabic;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color page =
        isDark ? const Color(0xFF072B23) : const Color(0xFFE6DBC7);
    final Color card =
        isDark ? const Color(0xFF0D3B30) : const Color(0xFFF7F0E2);
    final Color onSurface =
        isDark ? const Color(0xFFF7F3E8) : const Color(0xFF132A24);
    final Color onSurfaceVariant =
        isDark ? const Color(0xFFC9D2C8) : const Color(0xFF4C5F55);
    final Color gold =
        isDark ? const Color(0xFFD6AD65) : const Color(0xFF7A5518);
    final Color outlineVariant =
        isDark ? const Color(0xFF3B6B5A) : const Color(0xFFA6977C);

    final List<_MoreItem> islamicItems = <_MoreItem>[
      _MoreItem(
        title: strings.library,
        description: isArabic
            ? 'أمهات الكتب الإسلامية تقرأها في التطبيق'
            : 'Classic Islamic books to read in the app',
        icon: Icons.library_books_rounded,
        color: const Color(0xFF5E9B4E),
        onTap: () => _push(const LibraryScreen()),
      ),
      _MoreItem(
        title: isArabic ? 'القصص' : 'Stories',
        description: isArabic
            ? 'قصص الأنبياء والصحابة والقصص القرآني'
            : 'Prophets, companions and Quranic stories',
        icon: Icons.auto_stories_rounded,
        color: const Color(0xFF8A6D3B),
        onTap: () => _push(const StoriesScreen()),
      ),
      _MoreItem(
        title: isArabic ? 'الحج والعمرة' : 'Hajj and Umrah',
        description: isArabic
            ? 'دليل ومرافق الحج والعمرة خطوة بخطوة'
            : 'Step-by-step Hajj and Umrah guide',
        icon: Icons.mosque_rounded,
        color: const Color(0xFF9A7B2D),
        onTap: () => _push(const HajjUmrahScreen()),
      ),
      _MoreItem(
        title: isArabic ? 'رمضان' : 'Ramadan',
        description: isArabic
            ? 'الإمساكية ومدفع الإفطار والمسحراتي'
            : 'Imsakiya, iftar cannon and mesaharaty',
        icon: Icons.nightlight_round,
        color: const Color(0xFF7A4FA3),
        onTap: () => _push(const RamadanScreen()),
      ),
      _MoreItem(
        title: strings.hijriCalendar,
        description: isArabic
            ? 'التقويم الهجري الشهري والمناسبات ومحول التاريخ'
            : 'Monthly Hijri calendar, occasions and date converter',
        icon: Icons.calendar_month_rounded,
        color: const Color(0xFF5E7484),
        onTap: () => _push(const HijriCalendarScreen()),
      ),
      _MoreItem(
        title: strings.namesOfAllah,
        description: isArabic
            ? 'أسماء الله الحسنى ومعانيها'
            : 'The 99 Names of Allah and their meanings',
        icon: Icons.format_list_numbered_rounded,
        color: const Color(0xFFD69E1C),
        glyph: 'الله',
        onTap: () => _push(const AllahNamesScreen()),
      ),
    ];

    final List<_MoreItem> settingsItems = <_MoreItem>[
      _MoreItem(
        title: strings.profile,
        description: isArabic
            ? 'اسمك وصورتك في التطبيق'
            : 'Your name and photo in the app',
        icon: Icons.person_rounded,
        color: const Color(0xFF2E7D6B),
        onTap: () => _push(const ProfileScreen()),
      ),
      _MoreItem(
        title: isArabic ? 'الإعدادات العامة' : 'General Settings',
        description: isArabic
            ? 'الأذان والإشعارات والسمات واللغة'
            : 'Adhan, notifications, themes and language',
        icon: Icons.settings_rounded,
        color: const Color(0xFF546E7A),
        onTap: () => _push(const SettingsScreen()),
      ),
      _MoreItem(
        title: isArabic ? 'حول البرنامج' : 'About the app',
        description: isArabic
            ? 'عن رفيق الدرب وإصداره'
            : 'About Rafiq Al Darb and its version',
        icon: Icons.info_rounded,
        color: const Color(0xFF7A5518),
        onTap: () => _push(const AboutScreen()),
      ),
      _MoreItem(
        title: isArabic ? 'مشاركة التطبيق' : 'Share the app',
        description: isArabic
            ? 'شارك رفيق الدرب مع من تحب'
            : 'Share Rafiq Al Darb with those you love',
        icon: Icons.share_rounded,
        color: const Color(0xFF1F8A9E),
        onTap: () {
          const AdhkarShareService().shareText(
            isArabic
                ? 'رفيق الدرب — كل ما يحتاجه المسلم في تطبيق واحد. '
                    'تطبيق مجاني خالص لوجه الله تعالى وخالٍ تمامًا من '
                    'الإعلانات، نسألكم الدعاء بظهر الغيب.'
                : 'Rafiq Al Darb — everything a Muslim needs, in one app. '
                    'Completely free for the sake of Allah, with no ads.',
          );
        },
      ),
    ];

    final List<_MoreItem> visibleIslamic =
        islamicItems.where(_matches).toList();
    final List<_MoreItem> visibleSettings =
        settingsItems.where(_matches).toList();

    Widget groupTitle(String title) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
        child: Text(
          title,
          style: TextStyle(
            color: gold,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
        ),
      );
    }

    Widget itemRow(_MoreItem item) {
      final bool rtl = Directionality.of(context) == TextDirection.rtl;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: card,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: item.onTap,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: outlineVariant.withAlpha(120)),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: item.color,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: item.glyph != null
                          ? Text(
                              item.glyph!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                height: 1.1,
                              ),
                            )
                          : Icon(item.icon, color: Colors.white, size: 27),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: onSurface,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: onSurfaceVariant,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    rtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    color: gold,
                    size: 26,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: page,
      appBar: AppBar(
        backgroundColor: page,
        foregroundColor: onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          strings.more,
          style: TextStyle(
            color: onSurface,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
        children: <Widget>[
          TextField(
            controller: _searchController,
            onChanged: (String value) => setState(() => _query = value),
            style: TextStyle(color: onSurface, fontSize: 16),
            decoration: InputDecoration(
              hintText: isArabic
                  ? 'ابحث عن قسم أو إعداد'
                  : 'Search for a section or setting',
              hintStyle: TextStyle(color: onSurfaceVariant, fontSize: 15),
              prefixIcon: Icon(Icons.search_rounded, color: gold),
              filled: true,
              fillColor: card,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: gold, width: 1.6),
              ),
            ),
          ),
          if (visibleIslamic.isNotEmpty) ...<Widget>[
            groupTitle(
              isArabic ? 'أقسام إسلامية أخرى' : 'More Islamic Sections',
            ),
            for (final _MoreItem item in visibleIslamic) itemRow(item),
          ],
          if (visibleSettings.isNotEmpty) ...<Widget>[
            groupTitle(
              isArabic
                  ? 'الإعدادات والحساب وعن التطبيق'
                  : 'Settings, Account & About',
            ),
            for (final _MoreItem item in visibleSettings) itemRow(item),
          ],
          if (visibleIslamic.isEmpty && visibleSettings.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 36),
              child: Text(
                isArabic
                    ? 'لا توجد نتائج مطابقة لبحثك'
                    : 'No results match your search',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: onSurfaceVariant,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: AppBottomBar(
        selectedIndex: 4,
        onTap: _handleNavigationTap,
      ),
    );
  }
}
