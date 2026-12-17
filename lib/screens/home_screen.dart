import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../l10n/app_strings.dart';
import '../models/prayer_times.dart';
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
import '../widgets/app_logo.dart';
import '../widgets/location_controls.dart';
import '../widgets/user_avatar.dart';

/// الشاشة الرئيسية: الهوية، الملف الشخصي، التاريخان، الموقع، الصلاة القادمة
/// والعد التنازلي، بطاقات الصلوات الخمس، واختصارات الأقسام.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  void _push(Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => screen,
      ),
    );
  }

  Widget _barAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: 21),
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

    final List<_SectionItem> sections = <_SectionItem>[
      _SectionItem(
        label: strings.quran,
        icon: Icons.menu_book_rounded,
        onTap: () => _push(const QuranReaderScreen()),
      ),
      _SectionItem(
        label: strings.adhkar,
        icon: Icons.favorite_border_rounded,
        onTap: () => _push(
          PlaceholderScreen(
            title: strings.adhkar,
            description: strings.adhkarDescription,
            icon: Icons.favorite_border_rounded,
          ),
        ),
      ),
      _SectionItem(
        label: strings.tasbih,
        icon: Icons.radio_button_checked_rounded,
        onTap: () => _push(
          PlaceholderScreen(
            title: strings.tasbih,
            description: strings.tasbihDescription,
            icon: Icons.radio_button_checked_rounded,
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
        icon: Icons.explore_rounded,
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
    ];

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 60,
        titleSpacing: 12,
        title: const AppBrandTitle(logoSize: 36),
        actions: <Widget>[
          _barAction(
            icon: state.isDark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
            tooltip: strings.themeTooltip(isDark: state.isDark),
            onPressed: state.toggleTheme,
          ),
          _barAction(
            icon: Icons.translate_rounded,
            tooltip: strings.languageTooltip,
            onPressed: state.toggleLocale,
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
          _ProfileHeaderCard(onTap: () => _push(const ProfileScreen())),
          const SizedBox(height: 14),
          _DateCard(now: now, arabic: isArabic),
          const SizedBox(height: 14),
          const _LocationCard(),
          const SizedBox(height: 14),
          const _NextPrayerCard(),
          const SizedBox(height: 14),
          _PrayerTimesRow(now: now, arabic: isArabic),
          const SizedBox(height: 24),
          Text(
            strings.quickAccess,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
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
    );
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
  final VoidCallback onTap;
}

class _SectionTile extends StatelessWidget {
  const _SectionTile({required this.item, super.key});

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
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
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

class _ProfileHeaderCard extends StatelessWidget {
  const _ProfileHeaderCard({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Material(
      color: colors.surfaceContainer,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.gold.withAlpha(110)),
          ),
          child: Row(
            children: <Widget>[
              UserAvatar(profile: state.profile, size: 58),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      state.profile.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      strings.editProfile,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_left_rounded, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateCard extends StatelessWidget {
  const _DateCard({required this.now, required this.arabic, super.key});

  final DateTime now;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: <Widget>[
          _DateLine(
            icon: Icons.nights_stay_rounded,
            text: DateFormatter.hijri(now, arabic: arabic),
            emphasize: true,
          ),
          const SizedBox(height: 10),
          Divider(height: 1, color: colors.outlineVariant),
          const SizedBox(height: 10),
          _DateLine(
            icon: Icons.calendar_today_rounded,
            text: DateFormatter.gregorian(now, arabic: arabic),
            emphasize: false,
          ),
        ],
      ),
    );
  }
}

class _DateLine extends StatelessWidget {
  const _DateLine({
    required this.icon,
    required this.text,
    required this.emphasize,
    super.key,
  });

  final IconData icon;
  final String text;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Row(
      children: <Widget>[
        Icon(icon, size: 19, color: colors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: emphasize ? 15.5 : 13.5,
              fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final double? lat = state.latitude;
    final double? lng = state.longitude;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 8),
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
              Icon(Icons.location_on_rounded, color: colors.primary, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      state.locationLabel(strings),
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      state.hasLocation && lat != null && lng != null
                          ? '${lat.toStringAsFixed(3)}, ${lng.toStringAsFixed(3)}'
                          : strings.locationHint,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (state.locationBusy)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  ),
                )
              else
                IconButton.filledTonal(
                  onPressed: () => runLocationRefresh(context),
                  tooltip: strings.refreshLocation,
                  icon: const Icon(Icons.refresh_rounded),
                ),
            ],
          ),
          if (state.hasLocation)
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 2),
              child: TextButton.icon(
                onPressed: () => showManualLocationDialog(context),
                icon: const Icon(Icons.edit_rounded, size: 16),
                label: Text(strings.manualLocationName),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: const TextStyle(fontSize: 12.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NextPrayerCard extends StatefulWidget {
  const _NextPrayerCard({super.key});

  @override
  State<_NextPrayerCard> createState() => _NextPrayerCardState();
}

class _NextPrayerCardState extends State<_NextPrayerCard> {
  Timer? _timer;
  AppState? _state;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _state?.ensureScheduleCurrent();
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _state = AppScope.of(context);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isArabic = strings.isArabic;

    if (!state.hasLocation) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Column(
          children: <Widget>[
            Icon(Icons.schedule_rounded, color: colors.primary, size: 30),
            const SizedBox(height: 10),
            Text(
              strings.prayerTimesNotAvailable,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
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
      );
    }

    final DateTime now = DateTime.now();
    final PrayerEntry? next = state.nextPrayer(now);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: <Color>[AppColors.emerald, AppColors.deepGreen],
        ),
        border: Border.all(color: AppColors.gold.withAlpha(160)),
      ),
      child: next == null
          ? Text(
              strings.prayerTimesNotAvailable,
              style: const TextStyle(color: AppColors.cream, fontSize: 14),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.schedule_rounded,
                      color: AppColors.gold,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        strings.nextPrayer,
                        style: const TextStyle(
                          color: AppColors.gold,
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
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withAlpha(40),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          strings.tomorrow,
                          style: const TextStyle(
                            color: AppColors.gold,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        isArabic ? next.prayer.nameAr : next.prayer.nameEn,
                        style: const TextStyle(
                          color: AppColors.cream,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                      ),
                    ),
                    Text(
                      DateFormatter.clock(next.time, arabic: isArabic),
                      style: const TextStyle(
                        color: AppColors.cream,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  strings.remainingTime,
                  style: TextStyle(
                    color: AppColors.cream.withAlpha(200),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                _CountdownRow(remaining: next.time.difference(now)),
              ],
            ),
    );
  }
}

class _CountdownRow extends StatelessWidget {
  const _CountdownRow({required this.remaining, super.key});

  final Duration remaining;

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final Duration safe = remaining.isNegative ? Duration.zero : remaining;
    final int hours = safe.inHours;
    final int minutes = safe.inMinutes % 60;
    final int seconds = safe.inSeconds % 60;

    return Row(
      children: <Widget>[
        Expanded(child: _CountUnit(value: hours, label: strings.hoursLabel)),
        const SizedBox(width: 8),
        Expanded(
          child: _CountUnit(value: minutes, label: strings.minutesLabel),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _CountUnit(value: seconds, label: strings.secondsLabel),
        ),
      ],
    );
  }
}

class _CountUnit extends StatelessWidget {
  const _CountUnit({required this.value, required this.label, super.key});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.deepGreen.withAlpha(150),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gold.withAlpha(70)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            value.toString().padLeft(2, '0'),
            style: const TextStyle(
              color: AppColors.cream,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: AppColors.cream.withAlpha(190),
                fontSize: 10.5,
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
  const _PrayerTimesRow({required this.now, required this.arabic, super.key});

  final DateTime now;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final PrayerSchedule? schedule = state.schedule;

    if (schedule == null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Row(
          children: <Widget>[
            Icon(Icons.schedule_rounded, color: colors.onSurfaceVariant),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                strings.prayerTimesNotAvailable,
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final PrayerEntry? next = schedule.nextAfter(now);
    final List<Widget> tiles = <Widget>[];
    for (final Prayer prayer in Prayer.values) {
      final PrayerEntry? entry = schedule.todayEntry(prayer);
      tiles.add(
        Expanded(
          child: _PrayerTile(
            name: arabic ? prayer.nameAr : prayer.nameEn,
            time: entry == null
                ? '--:--'
                : DateFormatter.clock(entry.time, arabic: arabic),
            highlighted: next != null && next.prayer == prayer && next.time.day == now.day,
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
    required this.name,
    required this.time,
    required this.highlighted,
    super.key,
  });

  final String name;
  final String time;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 3),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlighted ? colors.primary : colors.outlineVariant,
          width: highlighted ? 1.6 : 1,
        ),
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
                color: highlighted ? colors.primary : colors.onSurface,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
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
                color: colors.onSurfaceVariant,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: highlighted ? colors.primary : Colors.transparent,
            ),
          ),
        ],
      ),
    );
  }
}
