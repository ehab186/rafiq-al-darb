import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../l10n/app_strings.dart';
import '../state/app_state.dart';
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
          Material(
            color: colors.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: colors.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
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
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text});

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
