import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../services/version_service.dart';
import '../theme/app_colors.dart';
import 'welcome_screen.dart';

/// صفحة «حول التطبيق»: النص المعتمد، اسم المطور، ورقم الإصدار من إعدادات البناء.
class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key, this.embedded = false});

  /// جوه مستطيل «حول البرنامج» في الإعدادات العامة من غير Scaffold.
  final bool embedded;

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  late final Future<String?> _versionFuture;

  @override
  void initState() {
    super.initState();
    _versionFuture = const VersionService().appVersion();
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;

    final List<Widget> content = <Widget>[
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset(
                'assets/images/rafiq_in_app_icon.png',
                width: 120,
                height: 120,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            strings.appName,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            strings.secondaryName,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.primary,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: strings.isArabic ? 2.4 : 0,
            ),
          ),
          const SizedBox(height: 20),
          WelcomeMessageCard(
            message: strings.welcomeMessage,
            translation: strings.isArabic ? null : strings.welcomeTranslation,
            translationLabel: strings.welcomeTranslationLabel,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              children: <Widget>[
                _InfoRow(
                  icon: Icons.person_outline_rounded,
                  label: strings.developerLabel,
                  value: strings.localizedDeveloperName,
                ),
                Divider(height: 20, color: colors.outlineVariant),
                FutureBuilder<String?>(
                  future: _versionFuture,
                  builder: (
                    BuildContext context,
                    AsyncSnapshot<String?> snapshot,
                  ) {
                    final bool loading =
                        snapshot.connectionState == ConnectionState.waiting;
                    final String value = loading
                        ? '...'
                        : (snapshot.data ?? strings.versionUnavailable);
                    return _InfoRow(
                      icon: Icons.info_outline_rounded,
                      label: strings.versionLabel,
                      value: value,
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              strings.versionSourceNote,
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 11.5,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: <Color>[AppColors.emerald, AppColors.deepGreen],
              ),
              border: Border.all(color: AppColors.gold.withAlpha(100)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  strings.appDescription,
                  style: const TextStyle(
                    color: AppColors.cream,
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  strings.freeNote,
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
    ];
    if (widget.embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: content,
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(strings.aboutApp)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
        children: content,
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Row(
      children: <Widget>[
        Icon(icon, color: colors.primary, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          textAlign: TextAlign.end,
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
