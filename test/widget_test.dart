import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rafiq_al_darb/app.dart';
import 'package:rafiq_al_darb/l10n/app_strings.dart';
import 'package:rafiq_al_darb/screens/home_screen.dart';
import 'package:rafiq_al_darb/screens/quran/quran_page_view.dart';
import 'package:rafiq_al_darb/screens/quran/quran_reader_screen.dart';
import 'package:rafiq_al_darb/screens/welcome_screen.dart';
import 'package:rafiq_al_darb/theme/app_colors.dart';

Future<void> _disposeTree(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

/// يضغط زر الرجوع في شريط التطبيق بغض النظر عن لغة الواجهة الحالية.
Future<void> _tapBack(WidgetTester tester) async {
  final Finder backButton = find.byType(BackButton);
  expect(backButton, findsOneWidget);
  await tester.tap(backButton);
}

/// يمرّر الحاوية الرئيسية حتى يظهر العنصر المطلوب ويصبح قابلًا للنقر.
Future<void> _scrollTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    240,
    scrollable: find.byType(Scrollable).first,
    maxScrolls: 30,
  );
  await tester.pumpAndSettle();
}

/// ينتظر اكتمال أي عمل غير متزامن حقيقي (مثل تحميل أصل أو قناة أصلية) ثم
/// يستقر بعد الإطارات الناتجة عنه.
Future<void> _settleAsync(WidgetTester tester) async {
  for (int i = 0; i < 20; i++) {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 25));
    });
    await tester.pump();
    if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
      break;
    }
  }
  await tester.pumpAndSettle();
}

Future<void> _openHome(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'welcome_seen': true,
  });
  await tester.pumpWidget(const RafiqAlDarbApp());
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    // لا تُورَّث ذاكرة أصول rootBundle المؤقتة بين الاختبارات، لأنها قد تحتفظ
    // بمستقبلات مرتبطة بمنطقة زمنية سابقة فلا تكتمل في الاختبار التالي.
    rootBundle.clear();
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('first run shows the literal welcome text and closes to home', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const RafiqAlDarbApp());
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(
      find.text(
        'رفيق الدرب تطبيق مجانى خالص لوجه الله تعالى وخالى تماماً من الاعلانات نسألكم الدعاء بظهر الغيب.',
      ),
      findsOneWidget,
    );
    expect(find.text('إغلاق'), findsOneWidget);

    final BuildContext context = tester.element(find.byType(WelcomeScreen));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(Theme.of(context).colorScheme.primary, AppColors.gold);

    await tester.ensureVisible(find.text('إغلاق'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إغلاق'));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('مستخدم رفيق الدرب'), findsOneWidget);
    expect(find.text('رفيق الدرب'), findsOneWidget);
    expect(find.text('حدّد موقعك لعرض مواقيت الصلاة.'), findsWidgets);

    await _scrollTo(tester, find.text('الأقسام والخدمات الإسلامية'));
    expect(find.text('الأقسام والخدمات الإسلامية'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('welcome_seen'), true);

    await _disposeTree(tester);
  });

  testWidgets('welcome close state persists so next launch opens home', (
    WidgetTester tester,
  ) async {
    await _openHome(tester);

    expect(find.byType(WelcomeScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('مستخدم رفيق الدرب'), findsOneWidget);

    await _disposeTree(tester);
  });

  testWidgets('home switches theme and language and stays RTL/LTR correct', (
    WidgetTester tester,
  ) async {
    await _openHome(tester);

    BuildContext context = tester.element(find.byType(HomeScreen));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(find.text('حدّد موقعك لعرض مواقيت الصلاة.'), findsWidgets);

    await tester.tap(find.byTooltip('التبديل إلى الوضع الفاتح'));
    await tester.pumpAndSettle();
    context = tester.element(find.byType(HomeScreen));
    expect(Theme.of(context).brightness, Brightness.light);
    expect(Theme.of(context).colorScheme.primary, AppColors.emerald);
    expect(find.byTooltip('التبديل إلى الوضع الداكن'), findsOneWidget);

    await tester.tap(find.byTooltip('التبديل إلى الإنجليزية'));
    await tester.pumpAndSettle();
    context = tester.element(find.byType(HomeScreen));
    expect(Directionality.of(context), TextDirection.ltr);
    expect(find.text('RAFIQ AL DARB'), findsWidgets);
    expect(
      find.text('Set your location to show prayer times.'),
      findsWidgets,
    );
    expect(find.text('User profile'), findsNothing);
    expect(find.text(AppStrings.developerName), findsNothing);

    await _scrollTo(tester, find.text('Islamic Sections & Services'));
    expect(find.text('Islamic Sections & Services'), findsOneWidget);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('locale_code'), 'en');
    expect(prefs.getString('theme_mode'), 'light');

    await _disposeTree(tester);
  });

  testWidgets('profile name is saved locally and reflected on home', (
    WidgetTester tester,
  ) async {
    await _openHome(tester);

    await tester.tap(find.text('مستخدم رفيق الدرب'));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'أحمد');
    await tester.ensureVisible(find.text('حفظ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.text('تم حفظ الملف الشخصي.'), findsOneWidget);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('user_name'), 'أحمد');

    await _tapBack(tester);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('أحمد'), findsOneWidget);

    await _disposeTree(tester);
  });

  testWidgets('about screen shows the approved text and developer name', (
    WidgetTester tester,
  ) async {
    const MethodChannel versionChannel = MethodChannel(
      'rafiq_al_darb/native',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      versionChannel,
      (MethodCall call) async => null,
    );
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(versionChannel, null);
    });

    await _openHome(tester);

    await tester.tap(find.byTooltip('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حول التطبيق'));
    await tester.pumpAndSettle();
    await _settleAsync(tester);

    expect(
      find.text(
        'رفيق الدرب تطبيق مجانى خالص لوجه الله تعالى وخالى تماماً من الاعلانات نسألكم الدعاء بظهر الغيب.',
      ),
      findsOneWidget,
    );
    expect(find.text('ايهاب الدسوقى'), findsOneWidget);
    expect(find.text('الإصدار'), findsOneWidget);
    expect(find.text('غير متاح'), findsOneWidget);

    await _disposeTree(tester);
  });

  testWidgets('notifications screen is disabled and explains the phase', (
    WidgetTester tester,
  ) async {
    await _openHome(tester);

    await tester.tap(find.byTooltip('الإشعارات'));
    await tester.pumpAndSettle();

    expect(find.text('الإشعارات والأذان'), findsOneWidget);
    expect(
      find.text(
        'لم يُنفذ نظام الأذان والإشعارات في هذه المرحلة، ولن يطلب التطبيق إذن الإشعارات الآن.',
      ),
      findsOneWidget,
    );
    final Iterable<SwitchListTile> switches = tester.widgetList<SwitchListTile>(
      find.byType(SwitchListTile),
    );
    expect(switches, isNotEmpty);
    for (final SwitchListTile tile in switches) {
      expect(tile.onChanged, isNull);
      expect(tile.value, false);
    }

    await _disposeTree(tester);
  });

  testWidgets(
    'quran reader loads index, navigates to a juz page, and opens options',
    (WidgetTester tester) async {
      await _openHome(tester);

      await _scrollTo(tester, find.text('المصحف'));
      await tester.tap(find.text('المصحف'));
      await tester.pump();
      await _settleAsync(tester);

      expect(find.byType(QuranReaderScreen), findsOneWidget);
      expect(find.text('الفاتحة'), findsWidgets);
      expect(find.textContaining('صفحة 1'), findsWidgets);

      await tester.tap(find.byTooltip('فهرس القرآن الكريم'));
      await tester.pumpAndSettle();
      expect(find.text('السور'), findsOneWidget);
      expect(find.text('الأجزاء'), findsOneWidget);
      expect(find.text('الانتقال إلى صفحة'), findsOneWidget);

      await tester.tap(find.text('الأجزاء'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('الجزء 4'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('الجزء 4'));
      await tester.pumpAndSettle();
      // الجزء الرابع يبدأ من الصفحة 62 داخل سورة آل عمران.
      expect(find.text('آل عمران'), findsWidgets);
      expect(find.textContaining('صفحة 62'), findsWidgets);

      await tester.tap(find.byTooltip('أدوات المصحف'));
      await tester.pumpAndSettle();
      expect(find.text('وضع القراءة'), findsOneWidget);
      expect(find.text('أفقي'), findsOneWidget);

      await tester.tap(find.text('أفقي'));
      await tester.pumpAndSettle();
      expect(find.text('آل عمران'), findsWidgets);
      expect(tester.takeException(), isNull);

      // إغلاق نافذة الخيارات بالضغط على الحاجز ثم الرجوع إلى الرئيسية.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('وضع القراءة'), findsNothing);

      await _tapBack(tester);
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(QuranReaderScreen), findsNothing);

      await _disposeTree(tester);
    },
  );

  testWidgets(
    'selecting a shared-page surah shows that surah in the reader',
    (WidgetTester tester) async {
      await _openHome(tester);

      await _scrollTo(tester, find.text('المصحف'));
      await tester.tap(find.text('المصحف'));
      await tester.pump();
      await _settleAsync(tester);
      expect(find.byType(QuranReaderScreen), findsOneWidget);

      await tester.tap(find.byTooltip('فهرس القرآن الكريم'));
      await tester.pumpAndSettle();

      // «الناس» تشترك في الصفحة 604 مع «الإخلاص» و«الفلق».
      await tester.enterText(find.byType(TextField).first, 'الناس');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'الناس'));
      await tester.pumpAndSettle();

      // يجب أن يظهر اسم السورة المختارة في عنوان AppBar وفي ترويسة صفحة
      // المصحف معًا، لا في أحدهما فقط.
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('الناس'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(QuranPageSheet),
          matching: find.text('الناس'),
        ),
        findsOneWidget,
      );
      expect(find.text('الإخلاص'), findsNothing);
      expect(find.textContaining('صفحة 604'), findsWidgets);
      expect(tester.takeException(), isNull);

      await _disposeTree(tester);
    },
  );

  testWidgets(
    'navigating to another page clears the selected surah override',
    (WidgetTester tester) async {
      await _openHome(tester);

      await _scrollTo(tester, find.text('المصحف'));
      await tester.tap(find.text('المصحف'));
      await tester.pump();
      await _settleAsync(tester);
      expect(find.byType(QuranReaderScreen), findsOneWidget);

      // اختيار «الناس» من الصفحة المشتركة 604.
      await tester.tap(find.byTooltip('فهرس القرآن الكريم'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'الناس');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'الناس'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('الناس'),
        ),
        findsOneWidget,
      );

      // الانتقال إلى صفحة أخرى بالتمرير الرأسي المعتاد (من 604 إلى 603).
      await tester.dragFrom(const Offset(20, 300), const Offset(0, 450));
      await tester.pumpAndSettle();

      // العنوان يتبع الصفحة الجديدة، واختيار «الناس» زال من ترويسة الصفحة.
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('الكافرون'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(QuranPageSheet),
          matching: find.text('الكافرون'),
        ),
        findsOneWidget,
      );
      expect(find.text('الناس'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(QuranPageSheet),
          matching: find.text('الإخلاص'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('صفحة 603'), findsWidgets);
      expect(tester.takeException(), isNull);

      await _disposeTree(tester);
    },
  );

  testWidgets(
    'auto scroll bar keeps the toggle centered with plus left and minus right',
    (WidgetTester tester) async {
      await _openHome(tester);

      await _scrollTo(tester, find.text('المصحف'));
      await tester.tap(find.text('المصحف'));
      await tester.pump();
      await _settleAsync(tester);
      expect(find.byType(QuranReaderScreen), findsOneWidget);

      await tester.tap(find.byTooltip('التمرير التلقائي'));
      await tester.pump();

      final Finder slower = find.byIcon(Icons.remove_rounded);
      final Finder faster = find.byIcon(Icons.add_rounded);
      final Finder toggle = find.ancestor(
        of: find.text('إيقاف'),
        matching: find.byType(TextButton),
      );
      final Finder speedValue = find.text('3');
      expect(slower, findsOneWidget);
      expect(faster, findsOneWidget);
      expect(toggle, findsOneWidget);
      expect(speedValue, findsOneWidget);

      final Offset slowerCenter = tester.getCenter(slower);
      final Offset fasterCenter = tester.getCenter(faster);
      final Offset toggleCenter = tester.getCenter(toggle);
      final Offset speedCenter = tester.getCenter(speedValue);
      // الترتيب المرئي من اليسار إلى اليمين: + ثم زر الإيقاف/التشغيل ثم السرعة ثم −.
      expect(fasterCenter.dx, lessThan(toggleCenter.dx));
      expect(toggleCenter.dx, lessThan(slowerCenter.dx));
      expect(speedCenter.dx, greaterThan(toggleCenter.dx));
      expect(speedCenter.dx, lessThan(slowerCenter.dx));

      // اللوحة متمركزة أفقيًا، والزر الأوسط في منتصفها تمامًا.
      final double screenWidth =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      expect(toggleCenter.dx, closeTo(screenWidth / 2, 0.5));

      // إيقاف التمرير قبل التفكيك حتى لا يبقى مؤقّت معلّقًا.
      await tester.tap(toggle);
      await tester.pump();
      expect(find.text('تشغيل'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _disposeTree(tester);
    },
  );

  testWidgets('compact screen fits welcome and home without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const RafiqAlDarbApp());
    await tester.pumpAndSettle();
    expect(find.text('إغلاق'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('إغلاق'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إغلاق'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('مستخدم رفيق الدرب'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final Finder scrollable = find.byType(Scrollable).first;
    await tester.drag(scrollable, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await _disposeTree(tester);
  });
}
