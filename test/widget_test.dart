import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rafiq_al_darb/app.dart';
import 'package:rafiq_al_darb/l10n/app_strings.dart';
import 'package:rafiq_al_darb/screens/home_screen.dart';
import 'package:rafiq_al_darb/screens/quran/quran_index_sheet.dart';
import 'package:rafiq_al_darb/screens/quran/quran_page_view.dart';
import 'package:rafiq_al_darb/screens/quran/quran_reader_screen.dart';
import 'package:rafiq_al_darb/screens/onboarding_screen.dart';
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

/// يختار سورة من فهرس السور المعروض حاليًا (شاشة الفهرس أو نافذتها).
Future<void> _selectSurahFromIndex(
  WidgetTester tester,
  String surahName,
) async {
  final Finder search = find.byType(TextField).first;
  await tester.enterText(search, surahName);
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(InkWell, surahName));
  await tester.pumpAndSettle();
}

/// يحدد قيمة السرعة الظاهرة داخل لوحة التمرير التلقائي دون الخلط مع رقم الصفحة.
Finder _autoSpeedLabel(String value) {
  return find.text('سرعة القراءة ($value)');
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

  testWidgets(
    'first run shows onboarding welcome, terms gate, then home on skip',
    (WidgetTester tester) async {
      await tester.pumpWidget(const RafiqAlDarbApp());
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(
        find.text(
          'رفيق الدرب تطبيق مجاني خالص لوجه الله تعالى وخالي تمامًا '
          'من الإعلانات، نسألكم الدعاء بظهر الغيب.',
        ),
        findsOneWidget,
      );
      expect(find.text('إغلاق'), findsOneWidget);

      final BuildContext context = tester.element(
        find.byType(OnboardingScreen),
      );
      expect(Directionality.of(context), TextDirection.rtl);
      expect(Theme.of(context).brightness, Brightness.dark);

      await tester.ensureVisible(find.text('إغلاق'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('إغلاق'));
      await tester.pumpAndSettle();

      // خطوة اللغة: الموافقة على الشروط بوابة قبل «التالي».
      expect(find.text('اللغة'), findsWidgets);
      expect(find.text('أوافق'), findsOneWidget);
      expect(find.text('الشروط والأحكام'), findsOneWidget);
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
      expect(
        find.text('برجاء الموافقة على الشروط والأحكام أولًا'),
        findsOneWidget,
      );
      expect(find.byType(HomeScreen), findsNothing);

      // الـCheckbox تحت الشاشة في خطوة اللغة، والـSnackBar بيغطي
      // الشريط السفلي لحد ما يعدي وقته.
      await tester.pump(const Duration(seconds: 5));
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
      expect(find.text('إعدادات المكان'), findsWidgets);

      await tester.tap(find.text('تخطي'));
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('مستخدم رفيق الدرب'), findsOneWidget);
      expect(find.text('رفيق الدرب'), findsWidgets);
      expect(find.text('حدّد موقعك لعرض مواقيت الصلاة.'), findsWidgets);

      await _scrollTo(tester, find.text('الأقسام والخدمات الإسلامية'));
      expect(find.text('الأقسام والخدمات الإسلامية'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('welcome_seen'), true);

      // إنهاء شاشات التثبيت بيجدول الأذان بعد 800ms؛ نعدي الوقت ده
      // عشان ما يفضلش Timer معلق بعد انتهاء الاختبار.
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      await _disposeTree(tester);
    },
  );

  testWidgets('welcome close state persists so next launch opens home', (
    WidgetTester tester,
  ) async {
    await _openHome(tester);

    expect(find.byType(OnboardingScreen), findsNothing);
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
    expect(find.text('الإعدادات العامة'), findsWidgets);
    await _scrollTo(tester, find.text('حول البرنامج'));
    await tester.tap(find.text('حول البرنامج'));
    await tester.pumpAndSettle();
    await _settleAsync(tester);
    await _scrollTo(tester, find.text('ايهاب الدسوقى'));

    expect(
      find.text(AppStrings.welcomeMessageArabic),
      findsOneWidget,
    );
    expect(find.text('ايهاب الدسوقى'), findsOneWidget);
    expect(find.text('الإصدار'), findsOneWidget);
    expect(find.text('غير متاح'), findsOneWidget);

    await _disposeTree(tester);
  });

  testWidgets(
    'notification settings live in general settings and are enabled',
    (WidgetTester tester) async {
      await _openHome(tester);

      // مفيش زرار إشعارات على الرئيسية؛ الإشعارات في الإعدادات العامة.
      expect(find.byTooltip('الإشعارات'), findsNothing);
      await tester.tap(find.byTooltip('الإعدادات'));
      await tester.pumpAndSettle();
      expect(find.text('الإعدادات العامة'), findsWidgets);

      await _scrollTo(tester, find.text('يوم الجمعة والصلاة على النبي'));
      await tester.tap(find.text('يوم الجمعة والصلاة على النبي'));
      await tester.pumpAndSettle();
      expect(
        find.text('تفعيل تنبيه الصلاة على النبي محمد'),
        findsOneWidget,
      );
      expect(
        find.text('تنبيه الصلاة على النبي محمد جميع أيام الأسبوع'),
        findsOneWidget,
      );
      final Iterable<Switch> switches = tester.widgetList<Switch>(
        find.byType(Switch),
      );
      expect(switches, isNotEmpty);
      for (final Switch tile in switches) {
        expect(tile.onChanged, isNotNull);
      }

      await _disposeTree(tester);
    },
  );

  testWidgets(
    'quran reader loads index, navigates to a juz page, and opens options',
    (WidgetTester tester) async {
      await _openHome(tester);

      await _scrollTo(tester, find.text('المصحف'));
      await tester.tap(find.text('المصحف'));
      await tester.pump();
      await _settleAsync(tester);

      expect(find.byType(QuranReaderScreen), findsOneWidget);
      // الدخول إلى المصحف يعرض فهرس السور أولًا وليس صفحة القراءة مباشرة.
      expect(find.byType(QuranIndexView), findsOneWidget);
      expect(find.byType(QuranPageSheet), findsNothing);
      expect(find.text('فهرس القرآن الكريم'), findsOneWidget);
      expect(find.text('السور'), findsOneWidget);
      expect(find.text('الأجزاء'), findsOneWidget);
      expect(find.text('الانتقال إلى صفحة'), findsOneWidget);

      await tester.tap(find.widgetWithText(Tab, 'الأجزاء'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('الجزء 4'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('الجزء 4'));
      await tester.pumpAndSettle();
      // الجزء الرابع يبدأ من الصفحة 62 داخل سورة آل عمران المستمرة من صفحة
      // سابقة، فلا يظهر هيدر بداية سورة لها داخل الصفحة ولا هيدر ثابت قديم.
      final Finder footer62 = find.byKey(
        const ValueKey<String>('quran-page-number-62'),
      );
      expect(footer62, findsOneWidget);
      expect(tester.widget<Text>(footer62).data, '- ٦٢ -');
      expect(find.textContaining('صفحة 62'), findsNothing);
      expect(find.textContaining('صفحة رقم'), findsNothing);
      expect(find.text('سورة آل عمران'), findsOneWidget);

      await tester.tap(find.byTooltip('أدوات المصحف'));
      await tester.pumpAndSettle();
      expect(find.text('وضع القراءة'), findsOneWidget);
      expect(find.text('أفقي'), findsOneWidget);

      await tester.tap(find.text('أفقي'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('quran-page-number-62')),
        findsOneWidget,
      );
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
      expect(find.byType(QuranIndexView), findsOneWidget);
      expect(find.byType(QuranPageSheet), findsNothing);

      // «الناس» تشترك في الصفحة 604 مع «الإخلاص» و«الفلق».
      await _selectSurahFromIndex(tester, 'الناس');

      // الصفحة 604 مشتركة بين الإخلاص والفلق والناس، ولكل سورة بداية فيها
      // هيدران داخل إطار الصفحة؛ ولا يوجد هيدر ثابت أو اسم سورة في شريط التطبيق.
      final Finder page604 = find.byKey(
        const ValueKey<String>('quran-page-604'),
      );
      expect(page604, findsOneWidget);
      // كبسولة الشريط العلوي فيها اسم السورة المختارة مجردًا.
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('الناس'),
        ),
        findsOneWidget,
      );
      // الإخلاص في الهيدر العلوي ومستطيلها، والفلق والناس في مستطيليهما.
      expect(
        find.descendant(of: page604, matching: find.text('سورة الإخلاص')),
        findsNWidgets(2),
      );
      expect(
        find.descendant(of: page604, matching: find.text('سورة الفلق')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: page604, matching: find.text('سورة الناس')),
        findsOneWidget,
      );
      expect(find.text('الجزء ٣٠'), findsOneWidget);
      expect(find.text('الحزب ٦٠'), findsOneWidget);
      expect(find.text('مكية'), findsNWidgets(3));
      expect(find.text('آياتها ٤'), findsOneWidget);
      expect(find.text('آياتها ٥'), findsOneWidget);
      expect(find.text('آياتها ٦'), findsOneWidget);
      expect(find.text('6 آيات'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('quran-page-number-604')),
        findsOneWidget,
      );
      expect(find.textContaining('صفحة 604'), findsNothing);
      expect(find.textContaining('صفحة رقم'), findsNothing);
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
      expect(find.byType(QuranIndexView), findsOneWidget);
      expect(find.byType(QuranPageSheet), findsNothing);

      // اختيار «الناس» من الصفحة المشتركة 604.
      await _selectSurahFromIndex(tester, 'الناس');
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('الناس'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('quran-page-604')),
          matching: find.text('سورة الناس'),
        ),
        findsOneWidget,
      );

      // الانتقال إلى صفحة أخرى بالتمرير الرأسي المعتاد (من 604 إلى 603).
      // سحبة كبيرة: اختيار «الناس» بينزل عند بداية السورة جوه الصفحة
      // 604 الطويلة، فالسحبة الصغيرة بتفضل جواها وما توصلش ل603.
      await tester.dragFrom(const Offset(20, 300), const Offset(0, 5000));
      await tester.pumpAndSettle();

      // الصفحة 603 تعرض ترويسات بدايات سورها الثلاث، واختيار «الناس» زال.
      final Finder page603 = find.byKey(
        const ValueKey<String>('quran-page-603'),
      );
      expect(page603, findsOneWidget);
      // بعد الانتقال لصفحة 603 الكبسولة بقت الكافرون.
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('الكافرون'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: page603, matching: find.text('سورة الكافرون')),
        findsNWidgets(2),
      );
      expect(
        find.descendant(of: page603, matching: find.text('سورة النصر')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: page603, matching: find.text('سورة المسد')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: page603, matching: find.text('الناس')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('الناس'),
        ),
        findsNothing,
      );
      final Finder page604 = find.byKey(
        const ValueKey<String>('quran-page-604'),
      );
      if (page604.evaluate().isNotEmpty) {
        expect(tester.widget<QuranPageSheet>(page604).surahOverride, isNull);
        // الهيدران جزء من محتوى الصفحة 604 دائمًا حتى بعد زوال الاختيار.
        expect(
          find.descendant(of: page604, matching: find.text('سورة الإخلاص')),
          findsNWidgets(2),
        );
      }
      expect(
        find.byKey(const ValueKey<String>('quran-page-number-603')),
        findsOneWidget,
      );
      expect(find.textContaining('صفحة 603'), findsNothing);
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
      await _selectSurahFromIndex(tester, 'الفاتحة');

      await tester.tap(find.byTooltip('التمرير التلقائي'));
      await tester.pump();

      final Finder slower = find.byIcon(Icons.remove_circle_outline_rounded);
      final Finder faster = find.byIcon(Icons.add_circle_outline_rounded);
      final Finder toggle = find.ancestor(
        of: find.byIcon(Icons.pause_rounded),
        matching: find.byType(FilledButton),
      );
      final Finder speedValue = _autoSpeedLabel('١');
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
      expect(speedCenter.dx, closeTo(toggleCenter.dx, 1));

      // اللوحة متمركزة أفقيًا، والزر الأوسط في منتصفها تمامًا.
      final double screenWidth =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      expect(toggleCenter.dx, closeTo(screenWidth / 2, 0.5));

      // إيقاف التمرير قبل التفكيك حتى لا يبقى مؤقّت معلّقًا.
      await tester.tap(toggle);
      await tester.pump();
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      expect(_autoSpeedLabel('١'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _disposeTree(tester);
    },
  );

  testWidgets(
    'horizontal auto scroll panel starts at speed 1, closes, and stops in place',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'welcome_seen': true,
        'reading_mode': 'horizontal',
      });
      await tester.pumpWidget(const RafiqAlDarbApp());
      await tester.pumpAndSettle();

      await _scrollTo(tester, find.text('المصحف'));
      await tester.tap(find.text('المصحف'));
      await tester.pump();
      await _settleAsync(tester);
      expect(find.byType(QuranReaderScreen), findsOneWidget);
      expect(find.byType(QuranIndexView), findsOneWidget);
      expect(find.byType(QuranPageSheet), findsNothing);
      await _selectSurahFromIndex(tester, 'الفاتحة');
      expect(
        find.byKey(const ValueKey<String>('quran-page-number-1')),
        findsOneWidget,
      );
      expect(find.textContaining('صفحة 1'), findsNothing);

      await tester.tap(find.byTooltip('التمرير التلقائي'));
      await tester.pump();

      final Finder slower = find.byIcon(Icons.remove_circle_outline_rounded);
      final Finder faster = find.byIcon(Icons.add_circle_outline_rounded);
      final Finder close = find.byTooltip('إغلاق');
      final Finder toggle = find.ancestor(
        of: find.byIcon(Icons.pause_rounded),
        matching: find.byType(FilledButton),
      );
      expect(_autoSpeedLabel('١'), findsOneWidget);
      expect(slower, findsOneWidget);
      expect(faster, findsOneWidget);
      expect(close, findsOneWidget);
      expect(toggle, findsOneWidget);

      // الترتيب المرئي: (+) على اليسار، ثم زر التشغيل/الإيقاف، ثم (−) على اليمين.
      final Offset fasterCenter = tester.getCenter(faster);
      final Offset toggleCenter = tester.getCenter(toggle);
      final Offset slowerCenter = tester.getCenter(slower);
      final Offset closeCenter = tester.getCenter(close);
      expect(fasterCenter.dx, lessThan(toggleCenter.dx));
      expect(toggleCenter.dx, lessThan(slowerCenter.dx));
      // زر X في أعلى شمال اللوحة في نفس صف زر التشغيل،
      // ولا يتداخل مع زر (−).
      expect(closeCenter.dx, lessThan(fasterCenter.dx));
      expect(closeCenter.dx, lessThan(toggleCenter.dx));
      expect(closeCenter.dy, closeTo(toggleCenter.dy, 1));
      expect(
        tester.getRect(close).overlaps(tester.getRect(slower)),
        isFalse,
      );

      // زر (+) يزيد السرعة وزر (−) يقللها بعد أول تشغيل.
      await tester.tap(faster);
      await tester.pump();
      expect(_autoSpeedLabel('٢'), findsOneWidget);
      await tester.tap(slower);
      await tester.pump();
      expect(_autoSpeedLabel('١'), findsOneWidget);

      final double screenWidth =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      expect(toggleCenter.dx, closeTo(screenWidth / 2, 0.5));

      // X يوقف التمرير ويخفي اللوحة مع البقاء في القارئ وعلى الصفحة نفسها.
      // يجب الضغط على X بعد إعادة البناء لأن موضع زر التشغيل لم يتغير.
      await tester.tap(find.byTooltip('إغلاق'));
      await tester.pump();
      expect(find.byTooltip('إغلاق'), findsNothing);
      expect(find.byIcon(Icons.pause_rounded), findsNothing);
      expect(find.byType(QuranReaderScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('quran-page-number-1')),
        findsOneWidget,
      );
      expect(find.textContaining('صفحة 1'), findsNothing);

      // حتى بعد تجاوز الفاصل الزمني للتمرير لا تتغير الصفحة.
      await tester.pump(const Duration(seconds: 4));
      expect(
        find.byKey(const ValueKey<String>('quran-page-number-1')),
        findsOneWidget,
      );
      expect(find.textContaining('صفحة 1'), findsNothing);
      expect(tester.takeException(), isNull);

      await _disposeTree(tester);
    },
  );

  testWidgets(
    'first horizontal auto activation resets saved speed to 1 and keeps later adjustments',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'welcome_seen': true,
        'reading_mode': 'horizontal',
        'horizontal_speed': 6,
      });
      await tester.pumpWidget(const RafiqAlDarbApp());
      await tester.pumpAndSettle();

      await _scrollTo(tester, find.text('المصحف'));
      await tester.tap(find.text('المصحف'));
      await tester.pump();
      await _settleAsync(tester);
      expect(find.byType(QuranReaderScreen), findsOneWidget);
      await _selectSurahFromIndex(tester, 'الفاتحة');

      await tester.tap(find.byTooltip('التمرير التلقائي'));
      await tester.pump();
      expect(_autoSpeedLabel('١'), findsOneWidget);
      expect(_autoSpeedLabel('٦'), findsNothing);

      await tester.tap(find.byIcon(Icons.add_circle_outline_rounded));
      await tester.pump();
      expect(_autoSpeedLabel('٢'), findsOneWidget);

      await tester.tap(find.byTooltip('إغلاق'));
      await tester.pump();
      expect(find.byTooltip('إغلاق'), findsNothing);

      // إعادة فتح اللوحة في الجلسة نفسها تحتفظ بسرعة المستخدم المعدّلة.
      await tester.tap(find.byTooltip('التمرير التلقائي'));
      await tester.pump();
      expect(_autoSpeedLabel('٢'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('إغلاق'));
      await tester.pump();
      await _disposeTree(tester);
    },
  );

  testWidgets('compact screen fits onboarding and home without overflow', (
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
    // خطوة اللغة وصف الموافقة على الشروط على شاشة ضيقة.
    expect(find.text('أوافق'), findsOneWidget);
    expect(find.text('الشروط والأحكام'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('تخطي'));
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
