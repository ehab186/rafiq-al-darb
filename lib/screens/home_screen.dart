import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../l10n/app_strings.dart';
import '../models/prayer_times.dart';
import '../models/user_profile.dart';
import '../screens/adhkar/adhkar_home_screen.dart';
import '../screens/favorites_screen.dart';
import '../screens/hadith_screen.dart';
import '../screens/more_screen.dart';
import '../screens/prayer_times_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/qibla_screen.dart';
import '../screens/quran/quran_reader_screen.dart';
import '../screens/quran_radio_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/tasbih_screen.dart';
import '../services/date_formatter.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/app_bottom_bar.dart';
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
  static const Color countdownStart = Color(0xFF0C4F3E);
  static const Color countdownEnd = Color(0xFF0A4536);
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
    Color(0xFF0A1D28), // الفجر: أزرق ليلي داكن.
    Color(0xFF2A2A16), // الظهر: زيتوني داكن.
    Color(0xFF0E352B), // العصر: أخضر داكن.
    Color(0xFF3E2018), // المغرب: بني داكن.
    Color(0xFF241E3A), // العشاء: بنفسجي ليلي داكن.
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
    page: Color(0xFF072B23),
    surfaceLowest: Color(0xFF05211B),
    surfaceLow: Color(0xFF0A332A),
    cardSurface: Color(0xFF0D3B30),
    sageSurface: Color(0xFF12453A),
    highestSurface: Color(0xFF1A5245),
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
    } else if (index == 4) {
      _push(const MoreScreen());
    }
  }

  // الترس والهلال واللغة بمقاس بصري متناسق ومساحة لمس واحدة متساوية.
  static const double _barActionTouchSize = 44;
  static const double _barActionIconSize = 26;
  static const double _barActionTextSize = 18;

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
        size: _barActionIconSize,
        color: _HomePalette.of(context).onSurface,
      ),
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(
        minWidth: _barActionTouchSize,
        minHeight: _barActionTouchSize,
      ),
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
      icon: SizedBox(
        width: _barActionIconSize,
        height: _barActionIconSize,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: _HomePalette.of(context).onSurface,
                fontSize: _barActionTextSize,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
                height: 1,
              ),
            ),
          ),
        ),
      ),
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(
        minWidth: _barActionTouchSize,
        minHeight: _barActionTouchSize,
      ),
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

    // الرئيسية ٨ أقسام يومية في صفين، مرتبة بالأولوية، وباقي
    // الأقسام والإعدادات في صفحة «المزيد» من الشريط السفلي.
    final List<_SectionItem> sections = <_SectionItem>[
      _SectionItem(
        label: strings.quran,
        icon: Icons.menu_book_rounded,
        color: const Color(0xFFC69A3E),
        onTap: () => _push(const QuranReaderScreen()),
      ),
      _SectionItem(
        label: strings.prayerTimes,
        icon: Icons.schedule_rounded,
        color: const Color(0xFFD96C2C),
        onTap: () => _push(const PrayerTimesScreen()),
      ),
      _SectionItem(
        label: strings.adhkar,
        icon: Icons.format_quote_rounded,
        color: const Color(0xFFB24258),
        onTap: () => _push(const AdhkarHomeScreen()),
      ),
      _SectionItem(
        label: strings.recitations,
        icon: Icons.radio_rounded,
        color: const Color(0xFF1F8A9E),
        onTap: () => _push(const QuranRadioScreen()),
      ),
      _SectionItem(
        label: strings.tasbih,
        icon: Icons.grain_rounded,
        color: const Color(0xFF845CC4),
        beads: true,
        onTap: () => _push(const TasbihScreen()),
      ),
      _SectionItem(
        label: strings.qibla,
        icon: Icons.mosque_rounded,
        color: const Color(0xFF4068BE),
        onTap: () => _push(const QiblaScreen()),
      ),
      _SectionItem(
        label: strings.hadith,
        icon: Icons.article_rounded,
        color: const Color(0xFFA85A44),
        onTap: () => _push(const HadithScreen()),
      ),
      _SectionItem(
        label: strings.favorites,
        icon: Icons.bookmark_rounded,
        color: const Color(0xFFC6363E),
        onTap: () => _push(const FavoritesScreen()),
      ),
    ];

    final Widget scaffold = Scaffold(
      backgroundColor: palette.page,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 74,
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
            icon: Icons.dark_mode_rounded,
            tooltip: strings.themeTooltip(isDark: state.isDark),
            onPressed: state.toggleTheme,
          ),
          _barAction(
            icon: Icons.settings_rounded,
            tooltip: strings.settings,
            onPressed: () => _push(const SettingsScreen()),
          ),
          const SizedBox(width: 2),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
        children: <Widget>[
          Text(
            strings.appName,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.onSurface,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            strings.slogan,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.goldAccent,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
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
          ValueListenableBuilder<DateTime>(
            valueListenable: _clock,
            builder: (BuildContext context, DateTime now, Widget? child) {
              return _PrayerTimesRow(now: now);
            },
          ),
          const SizedBox(height: 20),
          Text(
            strings.quickAccess,
            style: localTheme.textTheme.titleMedium?.copyWith(
              color: palette.onSurface,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.72,
            ),
            itemCount: sections.length,
            itemBuilder: (BuildContext context, int index) {
              return _SectionTile(item: sections[index]);
            },
          ),
        ],
      ),
      // أيقونة المايك عائمة على مستوى التطبيق كله من app.dart.
      bottomNavigationBar: AppBottomBar(
        selectedIndex: 0,
        onTap: (int index) => _handleNavigationTap(index, strings),
      ),
    );
    return Theme(data: localTheme, child: scaffold);
  }
}

class _SectionItem {
  const _SectionItem({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.glyph,
    this.beads = false,
  });

  final String label;
  final IconData icon;

  /// لون ثابت للقسم، يعرفه المستخدم من لونه.
  final Color color;
  final VoidCallback? onTap;

  /// كلمة تُرسم داخل الدائرة بدل الأيقونة (أسماء الله الحسنى).
  final String? glyph;

  /// أيقونة سبحة مرسومة (التسبيح).
  final bool beads;
}

class _SectionTile extends StatelessWidget {
  const _SectionTile({required this.item});

  final _SectionItem item;

  @override
  Widget build(BuildContext context) {
    final _HomePalette palette = _HomePalette.of(context);
    return Material(
      color: palette.cardSurface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.outlineVariant.withAlpha(120)),
          ),
          // FittedBox عشان الشاشات الضيقة والخط الكبير: المحتوى
          // يصغر على قد البلاطة بدل ما يفيض براها.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: item.color,
                  shape: BoxShape.circle,
                ),
                child: Center(child: _sectionGlyph()),
              ),
              const SizedBox(height: 6),
              Text(
                item.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: palette.onSurface,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionGlyph() {
    if (item.glyph != null) {
      return Text(
        item.glyph!,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 19,
          fontWeight: FontWeight.w800,
          height: 1.1,
        ),
      );
    }
    if (item.beads) {
      return const SizedBox(
        width: 32,
        height: 32,
        child: CustomPaint(painter: _BeadsPainter()),
      );
    }
    return Icon(item.icon, color: Colors.white, size: 28);
  }
}

/// سبحة: حبات بيضاء في دائرة وحبة ذهبية أسفلها.
class _BeadsPainter extends CustomPainter {
  const _BeadsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2 - 2);
    final double ring = size.width * 0.36;
    final Paint bead = Paint()..color = Colors.white;
    for (int i = 0; i < 14; i++) {
      final double angle = (i / 14) * 2 * math.pi;
      canvas.drawCircle(
        Offset(
          center.dx + ring * math.cos(angle),
          center.dy + ring * math.sin(angle),
        ),
        3.4,
        bead,
      );
    }
    canvas.drawCircle(
      Offset(center.dx, center.dy + ring + 6),
      4.2,
      Paint()..color = const Color(0xFFD6AD65),
    );
  }


  @override
  bool shouldRepaint(covariant _BeadsPainter oldDelegate) => false;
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

    final _HomePalette palette = _HomePalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(3, 2, 12, 2),
        decoration: BoxDecoration(
          color: palette.sageSurface,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          children: <Widget>[
            UserAvatar(profile: state.profile, size: 62),
            const SizedBox(width: 7),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                displayName,
                maxLines: 1,
                softWrap: false,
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
            ),
          ],
        ),
      ),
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
    final _HomePalette palette = _HomePalette.of(context);
    final DateTime? sunrise = state.schedule?.sunrise;

    final TextStyle dateStyle = TextStyle(
      color: palette.onSurface,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      height: 1.4,
    );
    final TextStyle sunriseStyle = TextStyle(
      color: palette.goldAccent,
      fontSize: 14.5,
      fontWeight: FontWeight.w700,
      height: 1.4,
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
              Text(
                DateFormatter.hijri(now, arabic: arabic),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.start,
                style: dateStyle,
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(strings.sunrise, style: sunriseStyle),
                Text(
                  sunrise == null
                      ? '--:--'
                      : DateFormatter.clock(sunrise, arabic: arabic),
                  style: sunriseStyle,
                ),
              ],
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.wb_twilight_rounded,
              size: 34,
              color: palette.goldAccent,
            ),
          ],
        ),
      ],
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

    final bool isTomorrow = next != null &&
        (next.time.year != now.year ||
            next.time.month != now.month ||
            next.time.day != now.day);
    final Duration remaining =
        next == null ? Duration.zero : next.time.difference(now);
    final Duration safe = remaining.isNegative ? Duration.zero : remaining;
    final String countdownTextValue =
        '${safe.inHours.toString().padLeft(2, '0')}:'
        '${(safe.inMinutes % 60).toString().padLeft(2, '0')}:'
        '${(safe.inSeconds % 60).toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: countdownGradient,
        ),
        border: Border.all(color: countdownAccent.withAlpha(170)),
      ),
      child: next == null || nextName == null
          ? Text(
              strings.prayerTimesNotAvailable,
              textAlign: TextAlign.center,
              style: TextStyle(color: countdownText, fontSize: 13.5),
            )
          : Column(
              children: <Widget>[
                Text(
                  isTomorrow
                      ? '${strings.remainingTimeForPrayer(nextName)} (${strings.tomorrow})'
                      : strings.remainingTimeForPrayer(nextName),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: countdownAccent,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    countdownTextValue,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      color: countdownText,
                      fontSize: 42,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _LocationPill(
                  label: state.homeLocationLabel(strings),
                  busy: state.locationBusy,
                  textColor: countdownText,
                  accentColor: countdownAccent,
                  onTap: () => runLocationRefresh(context),
                ),
              ],
            ),
    );
  }
}

/// زرار الموقع داخل مستطيل العد التنازلي: المدينة والدولة، والضغط يحدّث الموقع.
class _LocationPill extends StatelessWidget {
  const _LocationPill({
    required this.label,
    required this.busy,
    required this.textColor,
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final bool busy;
  final Color textColor;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: busy ? null : onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: accentColor.withAlpha(200)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (busy)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: accentColor,
                  ),
                )
              else
                Icon(Icons.location_on_rounded, color: accentColor, size: 20),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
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
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              name,
              maxLines: 1,
              style: TextStyle(
                color: nameColor,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              time,
              maxLines: 1,
              style: TextStyle(
                color: timeColor,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
