import 'dart:async';

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/app_strings.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/quran_radio_screen.dart';
import 'services/voice_commands.dart';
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

  /// مفتاح التنقل، تستخدمه أيقونة المايك العائمة في كل الأقسام.
  final GlobalKey<NavigatorState> _navigatorKey =
      GlobalKey<NavigatorState>();

  /// هل في صفحة فوق الرئيسية؟ زرار الرئيسية يظهر قدام المستخدم
  /// في كل الصفحات عشان ما يفضلش يرجع رجوع مرات كتير.
  final ValueNotifier<bool> _canGoHome = ValueNotifier<bool>(false);
  late final _HomeRouteObserver _homeObserver =
      _HomeRouteObserver(_canGoHome);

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
            navigatorKey: _navigatorKey,
            navigatorObservers: <NavigatorObserver>[
              _homeObserver,
              quranRadioRouteObserver,
            ],
            // أيقونة المايك عائمة في كل الأقسام بعد شاشات التثبيت،
            // وقابلة للسحب لأي مكان فاضي وموضعها محفوظ.
            builder: (BuildContext context, Widget? child) {
              return Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  if (child != null) child,
                  if (_state.ready && _state.welcomeSeen)
                    VoiceMicButton(navigatorKey: _navigatorKey),
                  if (_state.ready && _state.welcomeSeen)
                    ValueListenableBuilder<bool>(
                      valueListenable: _canGoHome,
                      builder: (BuildContext context, bool canGoHome,
                          Widget? child) {
                        // الزر يفضل مركبًا حتى وهو مخفي على الرئيسية،
                        // عشان موضعه المسحوب ما يضيعش بين الصفحات.
                        return _HomeButton(
                          navigatorKey: _navigatorKey,
                          visible: canGoHome,
                        );
                      },
                    ),
                ],
              );
            },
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
  const _RootRouter();

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    if (!state.ready) {
      return const _StartupScreen();
    }
    if (!state.welcomeSeen) {
      return const OnboardingScreen();
    }
    return const HomeScreen();
  }
}

class _StartupScreen extends StatelessWidget {
  const _StartupScreen();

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


/// يراقب التنقل: زرار الرئيسية يظهر أول ما تبقى في صفحة فوق
/// الرئيسية، ويختفي على الرئيسية نفسها.
class _HomeRouteObserver extends NavigatorObserver {
  _HomeRouteObserver(this.canGoHome);

  final ValueNotifier<bool> canGoHome;

  void _update(Route<dynamic>? route) {
    canGoHome.value = route != null && !route.isFirst;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _update(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _update(previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _update(newRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _update(previousRoute);
  }
}

/// زرار الصفحة الرئيسية العائم قدام المستخدم في كل الصفحات الداخلية،
/// زي المايك: قابل للمسك والتحريك بالصباع لأي مكان فاضي حتى لا ييجي
/// على الكتابة، وموضعه محفوظ. الدوسة العادية ترجعه للرئيسية على طول،
/// ويختفي على الرئيسية نفسها. زر مخصص بدون Tooltip ولا FAB لأنه
/// مركب فوق Navigator خارج Overlay.
class _HomeButton extends StatefulWidget {
  const _HomeButton({required this.navigatorKey, required this.visible});

  final GlobalKey<NavigatorState> navigatorKey;
  final bool visible;

  @override
  State<_HomeButton> createState() => _HomeButtonState();
}

class _HomeButtonState extends State<_HomeButton> {
  static const double _size = 56;
  static const String _xKey = 'home_button_x_fraction';
  static const String _yKey = 'home_button_y_fraction';

  /// موضع الزر كنسبة من مقاس الشاشة حتى يفضل في مكانه مع أي مقاس.
  Offset? _fraction;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPosition());
  }

  Future<void> _loadPosition() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final double? x = prefs.getDouble(_xKey);
    final double? y = prefs.getDouble(_yKey);
    if (!mounted || x == null || y == null) return;
    setState(() => _fraction = Offset(x, y));
  }

  Future<void> _savePosition() async {
    final Offset? fraction = _fraction;
    if (fraction == null) return;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_xKey, fraction.dx);
    await prefs.setDouble(_yKey, fraction.dy);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.visible) return const SizedBox.shrink();
    final Size screen = MediaQuery.sizeOf(context);
    final EdgeInsets padding = MediaQuery.paddingOf(context);
    final BuildContext? navContext = widget.navigatorKey.currentContext;
    final bool isArabic =
        navContext == null || AppStrings.of(navContext).isArabic;
    // المايك الوردي افتراضيًا يمين في العربية، فالرئيسية شمال فوق
    // الشريط السفلي، وبالعكس في الإنجليزية، لحد ما المستخدم يحركها.
    final Offset fraction = _fraction ??
        Offset(
          isArabic
              ? 16 / screen.width
              : (screen.width - 16 - _size) / screen.width,
          (screen.height - padding.bottom - 96 - _size) / screen.height,
        );
    final double maxLeft = screen.width - _size - 8;
    final double maxTop = screen.height - padding.bottom - _size - 8;
    final double left =
        (fraction.dx * screen.width).clamp(8.0, maxLeft).toDouble();
    final double top = (fraction.dy * screen.height)
        .clamp(padding.top + 8, maxTop)
        .toDouble();
    return Positioned(
      left: left,
      top: top,
      child: Semantics(
        button: true,
        label: isArabic
            ? 'الصفحة الرئيسية، اسحب لتحريك الزر'
            : 'Home page, drag to move the button',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          // السحب يبدأ فور اللمس من غير انتظار مسافة التردد،
          // فيتحرك الزر مع الصباع مباشرة بسلاسة زي المايك.
          dragStartBehavior: DragStartBehavior.down,
          onTap: () {
            widget.navigatorKey.currentState?.popUntil(
              (Route<dynamic> route) => route.isFirst,
            );
          },
          onPanUpdate: (DragUpdateDetails details) {
            // التراكم من الموضع الحالي المحفوظ في الحالة نفسها،
            // لا من left/top الملتقطين وقت البناء، عشان السحب
            // ما يبقاش بطيئًا وتضيع حركة الصباع.
            final Offset current = _fraction ?? fraction;
            setState(() {
              _fraction = Offset(
                ((current.dx * screen.width + details.delta.dx) / screen.width)
                    .clamp(8 / screen.width, maxLeft / screen.width)
                    .toDouble(),
                ((current.dy * screen.height + details.delta.dy) /
                        screen.height)
                    .clamp(
                      (padding.top + 8) / screen.height,
                      maxTop / screen.height,
                    )
                    .toDouble(),
              );
            });
          },
          onPanEnd: (_) => unawaited(_savePosition()),
          child: Container(
            width: _size,
            height: _size,
            decoration: BoxDecoration(
              color: const Color(0xFF0C4F3E),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFD4AF37), width: 2),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x55000000),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(
              Icons.home_rounded,
              size: 28,
              color: Color(0xFFF7F0E2),
            ),
          ),
        ),
      ),
    );
  }
}
