import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../l10n/app_strings.dart';
import '../models/prayer_times.dart';
import '../services/date_formatter.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/location_controls.dart';

/// شاشة مواقيت الصلاة اليومية مع الموقع وطريقة الحساب.
class PrayerTimesScreen extends StatelessWidget {
  const PrayerTimesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isArabic = strings.isArabic;
    final DateTime now = DateTime.now();
    final PrayerSchedule? schedule = state.schedule;
    final PrayerEntry? next = schedule?.nextAfter(now);

    return Scaffold(
      appBar: AppBar(title: Text(strings.prayerTimesTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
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
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        state.locationLabel(strings),
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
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
                Text(
                  DateFormatter.gregorian(now, arabic: isArabic),
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12.5,
                  ),
                ),
                if (state.hasLocation)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: TextButton.icon(
                      onPressed: () => showManualLocationDialog(context),
                      icon: const Icon(Icons.edit_rounded, size: 16),
                      label: Text(strings.manualLocationName),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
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
            )
          else
            Column(
              children: <Widget>[
                for (final Prayer prayer in Prayer.values) ...<Widget>[
                  _PrayerTimeRow(
                    name: isArabic ? prayer.nameAr : prayer.nameEn,
                    time: schedule.todayEntry(prayer) == null
                        ? '--:--'
                        : DateFormatter.clock(
                            schedule.todayEntry(prayer)!.time,
                            arabic: isArabic,
                          ),
                    highlighted: next != null &&
                        next.prayer == prayer &&
                        next.time.day == now.day,
                    isNextLabel: strings.nextPrayer,
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.gold.withAlpha(80)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.info_outline_rounded,
                      color: colors.primary,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        strings.methodLabel,
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  strings.methodEgypt,
                  style: TextStyle(
                    color: colors.primary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  strings.prayerMethodNote,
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
}

class _PrayerTimeRow extends StatelessWidget {
  const _PrayerTimeRow({
    required this.name,
    required this.time,
    required this.highlighted,
    required this.isNextLabel,
    super.key,
  });

  final String name;
  final String time;
  final bool highlighted;
  final String isNextLabel;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlighted ? colors.primary : colors.outlineVariant,
          width: highlighted ? 1.6 : 1,
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.schedule_rounded,
            color: highlighted ? colors.primary : colors.onSurfaceVariant,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: <Widget>[
                Text(
                  name,
                  style: TextStyle(
                    color: colors.onSurface,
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
                      color: colors.primary.withAlpha(30),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      isNextLabel,
                      style: TextStyle(
                        color: colors.primary,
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
              color: highlighted ? colors.primary : colors.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
