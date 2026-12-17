import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';
import '../widgets/app_logo.dart';

/// شاشة الترحيب التي تظهر في أول تشغيل فقط، وبها زر «إغلاق» يحفظ الحالة محليًا.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppStrings strings = AppStrings.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final bool isArabic = strings.isArabic;

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const <Color>[AppColors.forestGreen, AppColors.deepGreen]
                : const <Color>[AppColors.cream, AppColors.ivory],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const AppLogo(size: 132),
                    const SizedBox(height: 22),
                    Text(
                      strings.secondaryName,
                      textAlign: TextAlign.center,
                      textDirection:
                          isArabic ? TextDirection.ltr : TextDirection.rtl,
                      style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontSize: isArabic ? 12 : 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: isArabic ? 3.0 : 0,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        strings.appName,
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: theme.colorScheme.onSurface,
                          fontSize: isArabic ? 42 : 34,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      strings.slogan,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: isArabic ? 17 : 16,
                        fontWeight: FontWeight.w500,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 22),
                    _WelcomeMessageCard(
                      message: strings.welcomeMessage,
                      translation: isArabic
                          ? null
                          : strings.welcomeTranslation,
                      translationLabel: strings.welcomeTranslationLabel,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => AppScope.of(context).markWelcomeSeen(),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: Text(strings.close),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// بطاقة نص الترحيب المعتمد حرفيًا.
class WelcomeMessageCard extends StatelessWidget {
  const WelcomeMessageCard({
    required this.message,
    this.translation,
    this.translationLabel,
    super.key,
  });

  final String message;
  final String? translation;
  final String? translationLabel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.deepGreen.withAlpha(190)
            : AppColors.ivory,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.gold.withAlpha(140)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.favorite_border_rounded,
            color: colors.primary,
            size: 24,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w600,
              height: 1.9,
            ),
          ),
          if (translation != null) ...<Widget>[
            const SizedBox(height: 14),
            Divider(color: colors.outlineVariant),
            const SizedBox(height: 8),
            if (translationLabel != null)
              Text(
                translationLabel!,
                style: TextStyle(
                  color: colors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            const SizedBox(height: 6),
            Text(
              translation!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 14,
                height: 1.6,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
