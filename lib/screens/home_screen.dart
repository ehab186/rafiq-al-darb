import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../l10n/app_strings.dart';
import '../models/prayer_times.dart';
import '../models/user_profile.dart';
import '../screens/adhkar/adhkar_home_screen.dart';
import '../screens/notifications_screen.dart';
import '../screens/placeholder_screen.dart';
import '../screens/prayer_times_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/qibla_screen.dart';
import '../screens/quran/quran_reader_screen.dart';
import '../screens/settings_screen.dart';
import '../services/date_formatter.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/location_controls.dart';
import '../widgets/user_avatar.dart';

/// لوحة ألوان محلية للشاشة الرئيسية فقط، حتى لا تتأثر بقية الشاشات.
class _HomePalette {
  const _HomePalette({
    required this.isDark,
    required this.page,
    required this.surfaceLowest,
    required this.surfaceLow,
    required this.cardSurface,
    required this.sageSurface,
    required this.highestSurface,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.outline,
    required this.outlineVariant,
    required this.prayerCardOutline,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.goldAccent,
    required this.prayerCards,
    required this.prayerIcons,
    required this.highlightedPrayerIcons,
    required this.nextPrayerCard,
    required this.nextPrayerText,
    required this.nextPrayerBorder,
  });

  final bool isDark;
  final Color page;
  final Color surfaceLowest;
  final Color surfaceLow;
  final Color cardSurface;
  final Color sageSurface;
  final Color highestSurface;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color onSecondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color outline;
  final Color outlineVariant;
  final Color prayerCardOutline;
  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color onErrorContainer;
  final Color goldAccent;
  final List<Color> prayerCards;
  final List<Color> prayerIcons;
  final List<Color> highlightedPrayerIcons;
  final Color nextPrayerCard;
  final Color nextPrayerText;
  final Color nextPrayerBorder;

  /// ألوان مستطيل العد التنازلي الكبير في الوضع الداكن.
  static const Color countdownStart = Color(0xFF0D5C46);
  static const Color countdownEnd = Color(0xFF102D26);
  static const Color lightCountdownAccent = Color(0xFFD7E7F3);
  static const Color countdownGold = Color(0xFFD6AD65);
  static const Color countdownText = Color(0xFFF5F0E5);

  static const List<Color> _lightPrayerCards = <Color>[
    Color(0xFFF7F0E2),
    Color(0xFFF7F0E2),
    Color(0xFFF7F0E2),
    Color(0xFFF7F0E2),
    Color(0xFFF7F0E2),
  ];

  static const List<Color> _darkPrayerCards = <Color>[
    Color(0xFF0A1D28), // الفجر: أغمق من خلفية الصفحة.
    Color(0xFF1C2012), // الظهر: زيتوني داكن.
    Color(0xFF0A211C), // العصر: أخضر داكن.
    Color(0xFF241611), // المغرب: بني داكن.
    Color(0xFF171428), // العشاء: نيلي داكن.
  ];

  static const List<Color> _lightPrayerIcons = <Color>[
    Color(0xFF2E6C9E), // الفجر: أزرق.
    Color(0xFFA56F00), // الظهر: أصفر ذهبي.
    Color(0xFF2E6C9E), // العصر: أزرق.
    Color(0xFFB8531B), // المغرب: برتقالي.
    Color(0xFF68499A), // العشاء: موف.
  ];

  static const List<Color> _darkPrayerIcons = <Color>[
    Color(0xFF58A6E0), // الفجر: أزرق فاتح واضح على البطاقة الداكنة.
    Color(0xFFF2C94C), // الظهر: أصفر.
    Color(0xFF58A6E0), // العصر: أزرق.
    Color(0xFFF08A4B), // المغرب: برتقالي.
    Color(0xFFB08CE8), // العشاء: موف.
  ];

  static const List<Color> _darkHighlightedPrayerIcons = <Color>[
    Color(0xFF1F5F8B), // الفجر: أزرق داكن على الكريمي.
    Color(0xFF6E4900), // الظهر: ذهبي داكن على الكريمي.
    Color(0xFF1F5F8B), // العصر: أزرق داكن على الكريمي.
    Color(0xFF963D0E), // المغرب: برتقالي داكن على الكريمي.
    Color(0xFF553785), // العشاء: موف داكن على الكريمي.
  ];

  static const _HomePalette light = _HomePalette(
    isDark: false,
    page: Color(0xFFE6DBC7),
    surfaceLowest: Color(0xFFFBF6EA),
    surfaceLow: Color(0xFFF7F0E2),
    cardSurface: Color(0xFFF7F0E2),
    sageSurface: Color(0xFFDDE7D8),
    highestSurface: Color(0xFFCFDDCC),
    onSurface: Color(0xFF132A24),
    onSurfaceVariant: Color(0xFF4C5F55),
    primary: Color(0xFF0D5C46),
    onPrimary: Color(0xFFFBF6EA),
    primaryContainer: Color(0xFFDDE7D8),
    onPrimaryContainer: Color(0xFF0B3528),
    secondary: Color(0xFF7A5518),
    onSecondary: Color(0xFFFFF9EE),
    secondaryContainer: Color(0xFFF0E2C6),
    onSecondaryContainer: Color(0xFF4A3612),
    outline: Color(0xFF8A7656),
    outlineVariant: Color(0xFFA6977C),
    prayerCardOutline: Color(0xFF8A7656),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFF9DEDC),
    onErrorContainer: Color(0xFF410E0B),
    goldAccent: Color(0xFF7A5518),
    prayerCards: _lightPrayerCards,
    prayerIcons: _lightPrayerIcons,
    highlightedPrayerIcons: _lightPrayerIcons,
    nextPrayerCard: Color(0xFFF7F0E2),
    nextPrayerText: Color(0xFF132A24),
    nextPrayerBorder: Color(0xFF0D5C46),
  );

  static const _HomePalette dark = _HomePalette(
    isDark: true,
    page: Color(0xFF102D26),
    surfaceLowest: Color(0xFF081A15),
    surfaceLow: Color(0xFF0C231D),
    cardSurface: Color(0xFF173A31),
    sageSurface: Color(0xFF1D453A),
    highestSurface: Color(0xFF265246),
    onSurface: Color(0xFFF7F3E8),
    onSurfaceVariant: Color(0xFFC9D2C8),
    primary: Color(0xFFD6AD65),
    onPrimary: Color(0xFF102D26),
    primaryContainer: Color(0xFF0D5C46),
    onPrimaryContainer: Color(0xFFF7F3E8),
    secondary: Color(0xFFD6AD65),
    onSecondary: Color(0xFF102D26),
    secondaryContainer: Color(0xFF1B4036),
    onSecondaryContainer: Color(0xFFF5F0E5),
    outline: Color(0xFFD6AD65),
    outlineVariant: Color(0xFF3B6B5A),
    prayerCardOutline: Color(0xFF4A7C6B),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    goldAccent: Color(0xFFD6AD65),
    prayerCards: _darkPrayerCards,
    prayerIcons: _darkPrayerIcons,
    highlightedPrayerIcons: _darkHighlightedPrayerIcons,
    nextPrayerCard: Color(0xFFC8B383),
    nextPrayerText: Color(0xFF000000),
    nextPrayerBorder: Color(0xFF6E5320),
  );

  static _HomePalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  List<BoxShadow> get cardShadows => isDark
      ? const <BoxShadow>[]
      : const <BoxShadow>[
          BoxShadow(
            color: Color(0x14132A24),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ];

  ThemeData theme(ThemeData base) {
    final ColorScheme scheme = ColorScheme(
      brightness: isDark ? Brightness.dark : Brightness.light,
      primary: primary,
      onPrimary: onPrimary,
      secondary: secondary,
      onSecondary: onSecondary,
      error: error,
      onError: onError,
      surface: page,
      onSurface: onSurface,
    ).copyWith(
      primaryContainer: primaryContainer,
      onPrimaryContainer: onPrimaryContainer,
      secondaryContainer: secondaryContainer,
      onSecondaryContainer: onSecondaryContainer,
      tertiary: secondary,
      onTertiary: onSecondary,
      errorContainer: errorContainer,
      onErrorContainer: onErrorContainer,
      onSurfaceVariant: onSurfaceVariant,
      outline: outline,
      outlineVariant: outlineVariant,
      surfaceContainerLowest: surfaceLowest,
      surfaceContainerLow: surfaceLow,
      surfaceContainer: cardSurface,
      surfaceContainerHigh: sageSurface,
      surfaceContainerHighest: highestSurface,
    );
    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: page,
      dividerColor: outlineVariant,
      textTheme: base.textTheme.apply(
        bodyColor: onSurface,
        displayColor: onSurface,
      ),
      iconTheme: IconThemeData(color: onSurface),
    );
  }
}

/// الشاشة الرئيسية: الهوية، الملف الشخصي، التاريخان، الموقع، الصلاة القادمة
/// والعد التنازلي، بطاقات الصلوات الخمس، واختصارات الأقسام.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final ValueNotifier<DateTime> _clock;
  Timer? _clockTimer;
  AppState? _appState;

  @override
  void initState() {
    super.initState();
    _clock = ValueNotifier<DateTime>(DateTime.now());
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        return;
      }
      _appState?.ensureScheduleCurrent();
      _clock.value = DateTime.now();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _appState = AppScope.of(context);
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _clock.dispose();
    _appState = null;
    super.dispose();
  }

  void _push(Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => screen,
      ),
    );
  }

  void _handleNavigationTap(int index, AppStrings strings) {
    if (index == 1) {
      _push(const QuranReaderScreen());
    } else if (index == 2) {
      _push(const AdhkarHomeScreen());
    } else if (index == 3) {
      _push(const QiblaScreen());
    }
  }

  Widget _barAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(
        icon,
        size: 21,
        color: _HomePalette.of(context).onSurface,
      ),
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.all(8),
      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
    );
  }

  Widget _barTextAction({
    required String label,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Text(
        label,
        style: TextStyle(
          color: _HomePalette.of(context).onSurface,
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.all(8),
      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final DateTime now = DateTime.now();
    final bool isArabic = strings.isArabic;
    final _HomePalette palette = _HomePalette.of(context);
    final ThemeData localTheme = palette.theme(Theme.of(context));

    final List<_SectionItem> sections = <_SectionItem>[
      _SectionItem(
        label: strings.quran,
        icon: Icons.menu_book_rounded,
        onTap: () => _push(const QuranReaderScreen()),
      ),
      _SectionItem(
        label: strings.adhkar,
        icon: Icons.format_quote_rounded,
        onTap: () => _push(const AdhkarHomeScreen()),
      ),
      _SectionItem(
        label: strings.tasbih,
        icon: Icons.grain_rounded,
        onTap: () => _push(
          PlaceholderScreen(
            title: strings.tasbih,
            description: strings.tasbihDescription,
            icon: Icons.grain_rounded,
          ),
        ),
      ),
      _SectionItem(
        label: strings.prayerTimes,
        icon: Icons.schedule_rounded,
        onTap: () => _push(const PrayerTimesScreen()),
      ),
      _SectionItem(
        label: strings.qibla,
        icon: Icons.mosque_rounded,
        onTap: () => _push(const QiblaScreen()),
      ),
      _SectionItem(
        label: strings.hijriCalendar,
        icon: Icons.calendar_today_rounded,
        onTap: () => _push(
          PlaceholderScreen(
            title: strings.hijriCalendar,
            description: strings.hijriCalendarDescription,
            icon: Icons.calendar_today_rounded,
          ),
        ),
      ),
      _SectionItem(
        label: strings.hadith,
        icon: Icons.article_rounded,
        onTap: () => _push(
          PlaceholderScreen(
            title: strings.hadith,
            description: strings.hadithDescription,
            icon: Icons.article_rounded,
          ),
        ),
      ),
      _SectionItem(
        label: strings.library,
        icon: Icons.library_books_rounded,
        onTap: () => _push(
          PlaceholderScreen(
            title: strings.library,
            description: strings.libraryDescription,
            icon: Icons.library_books_rounded,
          ),
        ),
      ),
      _SectionItem(
        label: strings.recitations,
        icon: Icons.headphones_rounded,
        onTap: () => _push(
          PlaceholderScreen(
            title: strings.recitations,
            description: strings.recitationsDescription,
            icon: Icons.headphones_rounded,
          ),
        ),
      ),
      _SectionItem(
        label: strings.favorites,
        icon: Icons.bookmark_border_rounded,
        onTap: () => _push(
          PlaceholderScreen(
            title: strings.favorites,
            description: strings.favoritesDescription,
            icon: Icons.bookmark_border_rounded,
          ),
        ),
      ),
      _SectionItem(
        label: strings.search,
        icon: Icons.search_rounded,
        onTap: () => _push(
          PlaceholderScreen(
            title: strings.search,
            description: strings.searchDescription,
            icon: Icons.search_rounded,
          ),
        ),
      ),
      _SectionItem(
        label: strings.namesOfAllah,
        icon: Icons.format_list_numbered_rounded,
        onTap: null,
      ),
    ];

    final Widget scaffold = Scaffold(
      backgroundColor: palette.page,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 60,
        backgroundColor: palette.page,
        foregroundColor: palette.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 6,
        title: _HomeProfileButton(
          onTap: () => _push(const ProfileScreen()),
        ),
        actions: <Widget>[
          _barTextAction(
            label: strings.languageCodeLabel,
            tooltip: strings.languageTooltip,
            onPressed: state.toggleLocale,
          ),
          _barAction(
            icon: Icons.dark_mode_outlined,
            tooltip: strings.themeTooltip(isDark: state.isDark),
            onPressed: state.toggleTheme,
          ),
          _barAction(
            icon: Icons.notifications_none_rounded,
            tooltip: strings.notifications,
            onPressed: () => _push(const NotificationsScreen()),
          ),
          _barAction(
            icon: Icons.settings_rounded,
            tooltip: strings.settings,
            onPressed: () => _push(const SettingsScreen()),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
        children: <Widget>[
          const _HomeHeader(),
          const SizedBox(height: 12),
          ValueListenableBuilder<DateTime>(
            valueListenable: _clock,
            builder: (BuildContext context, DateTime now, Widget? child) {
              return _NextPrayerCard(now: now);
            },
          ),
          const SizedBox(height: 10),
          _DateSunriseRow(now: now, arabic: isArabic),
          const SizedBox(height: 12),
          const _LocationCard(),
          const SizedBox(height: 12),
          ValueListenableBuilder<DateTime>(
            valueListenable: _clock,
            builder: (BuildContext context, DateTime now, Widget? child) {
              return _PrayerTimesRow(now: now);
            },
          ),
          const SizedBox(height: 22),
          Text(
            strings.quickAccess,
            style: localTheme.textTheme.titleMedium?.copyWith(
              color: palette.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.98,
            ),
            itemCount: sections.length,
            itemBuilder: (BuildContext context, int index) {
              return _SectionTile(item: sections[index]);
            },
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (int index) =>
            _handleNavigationTap(index, strings),
        backgroundColor: palette.cardSurface,
        indicatorColor: palette.primary.withAlpha(36),
        destinations: <NavigationDestination>[
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: strings.home,
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon: const Icon(Icons.menu_book_rounded),
            label: strings.quranTabLabel,
          ),
          NavigationDestination(
            icon: const Icon(Icons.favorite_border_rounded),
            selectedIcon: const Icon(Icons.favorite_rounded),
            label: strings.adhkar,
          ),
          NavigationDestination(
            icon: const Icon(Icons.explore_outlined),
            selectedIcon: const Icon(Icons.explore_rounded),
            label: strings.qibla,
          ),
          NavigationDestination(
            icon: const Icon(Icons.more_horiz_rounded),
            label: strings.more,
          ),
        ],
      ),
    );
    return Theme(data: localTheme, child: scaffold);
  }
}

class _SectionItem {
  const _SectionItem({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
}

class _SectionTile extends StatelessWidget {
  const _SectionTile({required this.item});

  final _SectionItem item;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainer,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(item.icon, color: colors.primary, size: 28),
              const SizedBox(height: 8),
              Text(
                item.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeProfileButton extends StatelessWidget {
  const _HomeProfileButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final String savedName = state.profile.name.trim();
    final bool hasCustomName =
        savedName.isNotEmpty && savedName != UserProfile.defaultName;
    final String displayName =
        hasCustomName ? savedName : strings.userNamePlaceholder;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: EdgeInsets.zero,
        child: Row(
          children: <Widget>[
            UserAvatar(profile: state.profile, size: 60),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: hasCustomName &&
                        RegExp(
                          r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]',
                        ).hasMatch(displayName)
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                style: TextStyle(
                  color: hasCustomName
                      ? colors.onSurface
                      : colors.onSurfaceVariant,
                  fontFamily: hasCustomName ? null : 'serif',
                  fontSize: 17,
                  fontWeight: hasCustomName ? FontWeight.w700 : FontWeight.w600,
                  letterSpacing: hasCustomName ? 0.0 : 0.3,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          strings.appName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 23,
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          strings.slogan,
          maxLines: 2,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: colors.onSurfaceVariant,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _DateSunriseRow extends StatelessWidget {
  const _DateSunriseRow({
    required this.now,
    required this.arabic,
  });

  final DateTime now;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final DateTime? sunrise = state.schedule?.sunrise;

    final TextStyle dateStyle = TextStyle(
      color: colors.onSurface,
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
      height: 1.35,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                DateFormatter.gregorian(now, arabic: arabic),
                textAlign: TextAlign.start,
                style: dateStyle,
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      DateFormatter.hijri(now, arabic: arabic),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.start,
                      style: dateStyle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Icon(
                    Icons.nights_stay_rounded,
                    size: 14,
                    color: colors.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.wb_sunny_rounded,
                  size: 15,
                  color: _HomePalette.of(context).goldAccent,
                ),
                const SizedBox(width: 4),
                Text(
                  strings.sunrise,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              sunrise == null
                  ? '--:--'
                  : DateFormatter.clock(sunrise, arabic: arabic),
              style: dateStyle,
            ),
          ],
        ),
      ],
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard();

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final _HomePalette palette = _HomePalette.of(context);
    final bool isDark = palette.isDark;
    // الوضع الفاتح فقط: خلفية زرقاء بلون خانات العد التنازلي ونص وأيقونة بيضاء.
    final Color cardColor = isDark
        ? colors.surfaceContainer
        : AppColors.lightCountdownUnit;
    final Color textColor = isDark ? colors.onSurface : Colors.white;
    final Color iconColor = isDark ? colors.primary : Colors.white;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: palette.cardShadows,
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.location_on_rounded, color: iconColor, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              state.homeLocationLabel(strings),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor,
                fontSize: isDark ? 13.5 : 14.5,
                fontWeight: FontWeight.w700,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(width: 6),
          if (state.locationBusy)
            const Padding(
              padding: EdgeInsets.all(9),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton.filledTonal(
              onPressed: () => runLocationRefresh(context),
              tooltip: strings.refreshLocation,
              iconSize: 19,
              padding: const EdgeInsets.all(8),
              constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
    );
  }
}

class _NextPrayerCard extends StatelessWidget {
  const _NextPrayerCard({required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final _HomePalette palette = _HomePalette.of(context);
    final bool isArabic = strings.isArabic;
    final Color countdownText = palette.isDark
        ? AppColors.cream
        : const Color(0xFFFBF6EA);
    final Color countdownAccent = palette.isDark
        ? AppColors.gold
        : _HomePalette.lightCountdownAccent;
    final Color lightCountdownBlue = palette.prayerIcons[Prayer.asr.index];
    final List<Color> countdownGradient = palette.isDark
        ? const <Color>[
            _HomePalette.countdownStart,
            _HomePalette.countdownEnd,
          ]
        : <Color>[
            Color.lerp(lightCountdownBlue, Colors.black, 0.24)!,
            Color.lerp(lightCountdownBlue, Colors.black, 0.30)!,
          ];

    if (!state.hasLocation) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Column(
          children: <Widget>[
            Icon(Icons.schedule_rounded, color: colors.primary, size: 26),
            const SizedBox(height: 8),
            Text(
              strings.prayerTimesNotAvailable,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: state.locationBusy
                  ? null
                  : () => runLocationRefresh(context),
              icon: const Icon(Icons.my_location_rounded, size: 17),
              label: Text(strings.setLocation),
            ),
          ],
        ),
      );
    }

    final PrayerEntry? next = state.nextPrayer(now);
    final String? nextName = next == null
        ? null
        : (isArabic ? next.prayer.nameAr : next.prayer.nameEn);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: countdownGradient,
        ),
        border: Border.all(color: countdownAccent.withAlpha(150)),
      ),
      child: next == null || nextName == null
          ? Text(
              strings.prayerTimesNotAvailable,
              style: TextStyle(color: countdownText, fontSize: 13.5),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.schedule_rounded,
                      color: countdownAccent,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        strings.remainingTimeForPrayer(nextName),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: countdownAccent,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (next.time.year != now.year ||
                        next.time.month != now.month ||
                        next.time.day != now.day)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: countdownAccent.withAlpha(40),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          strings.tomorrow,
                          style: TextStyle(
                            color: countdownAccent,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        nextName,
                        style: TextStyle(
                          color: countdownText,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                      ),
                    ),
                    Text(
                      DateFormatter.clock(next.time, arabic: isArabic),
                      style: TextStyle(
                        color: countdownText,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _CountdownRow(remaining: next.time.difference(now)),
              ],
            ),
    );
  }
}

class _CountdownRow extends StatelessWidget {
  const _CountdownRow({required this.remaining});

  final Duration remaining;

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final Duration safe = remaining.isNegative ? Duration.zero : remaining;
    final int hours = safe.inHours;
    final int minutes = safe.inMinutes % 60;
    final int seconds = safe.inSeconds % 60;

    // ترتيب الخانات: الثواني في موضع الساعات السابق، ثم الدقائق، ثم الساعات
    // في موضع الثواني السابق (العنصر الأول يبدأ من جهة البداية في RTL/LTR).
    return Row(
      children: <Widget>[
        Expanded(
          child: _CountUnit(value: seconds, label: strings.secondsLabel),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _CountUnit(value: minutes, label: strings.minutesLabel),
        ),
        const SizedBox(width: 6),
        Expanded(child: _CountUnit(value: hours, label: strings.hoursLabel)),
      ],
    );
  }
}

class _CountUnit extends StatelessWidget {
  const _CountUnit({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final bool isDark = _HomePalette.of(context).isDark;
    final _HomePalette palette = _HomePalette.of(context);
    final Color unitText = isDark
        ? AppColors.cream
        : const Color(0xFFFBF6EA);
    final Color unitAccent = isDark
        ? AppColors.gold
        : _HomePalette.lightCountdownAccent;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.deepGreen.withAlpha(150)
            : palette.prayerIcons[Prayer.asr.index],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: unitAccent.withAlpha(isDark ? 70 : 90)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            value.toString().padLeft(2, '0'),
            style: TextStyle(
              color: unitText,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 1),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: unitText.withAlpha(isDark ? 190 : 210),
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrayerTimesRow extends StatelessWidget {
  const _PrayerTimesRow({required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final _HomePalette palette = _HomePalette.of(context);
    final PrayerSchedule? schedule = state.schedule;

    if (schedule == null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: palette.cardSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: palette.outlineVariant),
          boxShadow: palette.cardShadows,
        ),
        child: Row(
          children: <Widget>[
            Icon(Icons.schedule_rounded, color: palette.onSurfaceVariant),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                strings.prayerTimesNotAvailable,
                style: TextStyle(
                  color: palette.onSurfaceVariant,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final bool arabic = strings.isArabic;
    final PrayerEntry? next = schedule.nextAfter(now);
    final List<Widget> tiles = <Widget>[];
    for (final Prayer prayer in Prayer.values) {
      final bool highlighted = next != null && next.prayer == prayer;
      final PrayerEntry? entry =
          highlighted ? next : schedule.todayEntry(prayer);
      tiles.add(
        Expanded(
          child: _PrayerTile(
            prayer: prayer,
            name: arabic ? prayer.nameAr : prayer.nameEn,
            time: entry == null
                ? '--:--'
                : DateFormatter.clock(entry.time, arabic: arabic),
            highlighted: highlighted,
          ),
        ),
      );
    }

    final List<Widget> spaced = <Widget>[];
    for (int i = 0; i < tiles.length; i++) {
      if (i > 0) {
        spaced.add(const SizedBox(width: 6));
      }
      spaced.add(tiles[i]);
    }

    return Row(children: spaced);
  }
}

/// أيقونة ممتلئة وملونة لكل صلاة، تُرسم من أيقونات Material أو CustomPaint.
class _PrayerIcon extends StatelessWidget {
  const _PrayerIcon({required this.prayer, required this.color});

  final Prayer prayer;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return switch (prayer) {
      Prayer.fajr => Icon(Icons.nightlight_round, size: 25, color: color),
      Prayer.dhuhr => Icon(Icons.wb_sunny_rounded, size: 25, color: color),
      Prayer.asr => SizedBox(
          width: 27,
          height: 27,
          child: Stack(
            children: <Widget>[
              Positioned(
                top: 0,
                right: 0,
                child: Icon(Icons.wb_sunny_rounded, size: 14, color: color),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                child: Icon(Icons.cloud_rounded, size: 22, color: color),
              ),
            ],
          ),
        ),
      Prayer.maghrib => SizedBox(
          width: 26,
          height: 26,
          child: CustomPaint(painter: _HorizonSunPainter(color: color)),
        ),
      Prayer.isha => Icon(Icons.nightlight_round, size: 25, color: color),
    };
  }
}

/// نصف قرص شمس فوق خط أفقي (المغرب).
class _HorizonSunPainter extends CustomPainter {
  const _HorizonSunPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final double centerX = size.width / 2;
    final double baseY = size.height * 0.62;
    final double radius = size.width * 0.30;
    final Rect disc = Rect.fromCircle(
      center: Offset(centerX, baseY),
      radius: radius,
    );
    final Path halfDisc = Path()
      ..moveTo(disc.left, baseY)
      ..arcTo(disc, math.pi, math.pi, false)
      ..close();
    final Paint fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawPath(halfDisc, fill);

    final Paint line = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final double lineY = size.height * 0.80;
    canvas.drawLine(
      Offset(size.width * 0.08, lineY),
      Offset(size.width * 0.92, lineY),
      line,
    );
  }

  @override
  bool shouldRepaint(covariant _HorizonSunPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _PrayerTile extends StatelessWidget {
  const _PrayerTile({
    required this.prayer,
    required this.name,
    required this.time,
    required this.highlighted,
  });

  final Prayer prayer;
  final String name;
  final String time;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final _HomePalette palette = _HomePalette.of(context);
    final bool highlightedCream = palette.isDark && highlighted;
    final Color background = highlightedCream
        ? palette.nextPrayerCard
        : (!palette.isDark && highlighted
              ? palette.sageSurface
              : palette.prayerCards[prayer.index]);
    final Color iconColor = highlightedCream
        ? palette.highlightedPrayerIcons[prayer.index]
        : palette.prayerIcons[prayer.index];
    final Color nameColor = highlightedCream
        ? palette.nextPrayerText
        : (palette.isDark ? Colors.white : palette.onSurface);
    final Color timeColor =
        highlightedCream ? palette.nextPrayerText : palette.goldAccent;
    final Color borderColor = highlightedCream
        ? palette.nextPrayerBorder
        : (highlighted ? palette.primary : palette.prayerCardOutline);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: borderColor,
          width: highlighted ? (palette.isDark ? 1.8 : 2.5) : 1,
        ),
        boxShadow: palette.cardShadows,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _PrayerIcon(prayer: prayer, color: iconColor),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              name,
              maxLines: 1,
              style: TextStyle(
                color: nameColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              time,
              maxLines: 1,
              style: TextStyle(
                color: timeColor,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
