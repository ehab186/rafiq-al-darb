import 'package:material_ui/material_ui.dart';

import 'l10n/app_strings.dart';
import 'screens/home_screen.dart';
import 'screens/welcome_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'widgets/app_logo.dart';

/// يوفر حالة التطبيق لكل الشاشات عبر شجرة الواجهة.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({required AppState state, required super.child, super.key})
      : super(notifier: state);

  static AppState of(BuildContext context) {
    final AppScope? scope =
        context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this context.');
    return scope!.notifier!;
  }
}

class RafiqAlDarbApp extends StatefulWidget {
  const RafiqAlDarbApp({super.key, this.state});

  /// حالة جاهزة تُمرَّر في الاختبارات؛ تُنشأ حالة جديدة إن لم تُمرَّر.
  final AppState? state;

  @override
  State<RafiqAlDarbApp> createState() => _RafiqAlDarbAppState();
}

class _RafiqAlDarbAppState extends State<RafiqAlDarbApp> {
  late final AppState _state;
  late final bool _ownsState;

  @override
  void initState() {
    super.initState();
    _ownsState = widget.state == null;
    _state = widget.state ?? AppState();
    if (_ownsState) {
      _state.load();
    }
  }

  @override
  void dispose() {
    if (_ownsState) {
      _state.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _state,
      builder: (BuildContext context, Widget? child) {
        return AppScope(
          state: _state,
          child: MaterialApp(
            onGenerateTitle: (BuildContext context) =>
                AppStrings.of(context).appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: _state.themeMode,
            locale: _state.locale,
            supportedLocales: AppStrings.supportedLocales,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: const _RootRouter(),
          ),
        );
      },
    );
  }
}

/// يختار الشاشة الأولى: شاشة الترحيب في أول تشغيل فقط، ثم الرئيسية.
class _RootRouter extends StatelessWidget {
  const _RootRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    if (!state.ready) {
      return const _StartupScreen();
    }
    if (!state.welcomeSeen) {
      return const WelcomeScreen();
    }
    return const HomeScreen();
  }
}

class _StartupScreen extends StatelessWidget {
  const _StartupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AppLogo(size: 96),
            SizedBox(height: 24),
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}
