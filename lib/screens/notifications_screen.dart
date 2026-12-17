import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';

/// شاشة الإشعارات والأذان: عناصر مستقبلية معطلة بوضوح في هذه المرحلة.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;

    final List<(IconData, String)> items = <(IconData, String)>[
      (Icons.notifications_none_rounded, strings.adhanToggleTitle),
      (Icons.schedule_rounded, strings.perPrayerNotificationsTitle),
      (Icons.access_time_rounded, strings.prePrayerAlertTitle),
      (Icons.volume_up_rounded, strings.soundVibrationTitle),
      (Icons.headphones_rounded, strings.adhanSoundOptionsTitle),
      (Icons.record_voice_over_rounded, strings.flipSilenceTitle),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(strings.notificationsTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.info_outline_rounded, color: colors.primary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    strings.notificationsPhaseNote,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 13,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              children: <Widget>[
                for (int i = 0; i < items.length; i++) ...<Widget>[
                  if (i > 0) Divider(height: 1, color: colors.outlineVariant),
                  SwitchListTile(
                    value: false,
                    onChanged: null,
                    secondary: Icon(items[i].$1),
                    title: Text(items[i].$2),
                    subtitle: Text(strings.notImplementedLabel),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
