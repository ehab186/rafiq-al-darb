import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../l10n/app_strings.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import 'about_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';

/// الإعدادات: المظهر، اللغة، الملف الشخصي، الإشعارات، وحول التطبيق.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => screen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(strings.settings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          _SectionLabel(text: strings.theme),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: <ButtonSegment<ThemeMode>>[
              ButtonSegment<ThemeMode>(
                value: ThemeMode.dark,
                label: Text(strings.darkMode),
              ),
              ButtonSegment<ThemeMode>(
                value: ThemeMode.light,
                label: Text(strings.lightMode),
              ),
            ],
            selected: <ThemeMode>{state.themeMode},
            onSelectionChanged: (Set<ThemeMode> selection) {
              state.setThemeMode(selection.first);
            },
          ),
          const SizedBox(height: 22),
          _SectionLabel(text: strings.language),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: <ButtonSegment<String>>[
              ButtonSegment<String>(
                value: 'ar',
                label: Text(strings.arabic),
              ),
              ButtonSegment<String>(
                value: 'en',
                label: Text(strings.english),
              ),
            ],
            selected: <String>{state.locale.languageCode},
            onSelectionChanged: (Set<String> selection) {
              state.setLocale(Locale(selection.first));
            },
          ),
          const SizedBox(height: 22),
          Container(
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.person_outline_rounded),
                  title: Text(strings.profile),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: () => _push(context, const ProfileScreen()),
                ),
                Divider(height: 1, color: colors.outlineVariant),
                ListTile(
                  leading: const Icon(Icons.notifications_none_rounded),
                  title: Text(strings.notifications),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: () => _push(context, const NotificationsScreen()),
                ),
                Divider(height: 1, color: colors.outlineVariant),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: Text(strings.aboutApp),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: () => _push(context, const AboutScreen()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.gold.withAlpha(90),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.verified_rounded, color: colors.primary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    strings.privacyNote,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12.5,
                      height: 1.6,
                    ),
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurface,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
