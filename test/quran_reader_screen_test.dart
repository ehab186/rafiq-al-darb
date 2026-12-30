import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rafiq_al_darb/app.dart';
import 'package:rafiq_al_darb/l10n/app_strings.dart';
import 'package:rafiq_al_darb/models/quran_ayah_map.dart';
import 'package:rafiq_al_darb/models/quran_content_models.dart';
import 'package:rafiq_al_darb/models/quran_index.dart';
import 'package:rafiq_al_darb/screens/quran/quran_index_sheet.dart';
import 'package:rafiq_al_darb/screens/quran/quran_page_view.dart';
import 'package:rafiq_al_darb/screens/quran/quran_reader_screen.dart';
import 'package:rafiq_al_darb/services/quran_repository.dart';
import 'package:rafiq_al_darb/state/app_state.dart';
import 'package:rafiq_al_darb/theme/app_colors.dart';

class _FileAssetBundle extends AssetBundle {
  _FileAssetBundle()
    : _contents = <String, String>{
        QuranRepository.indexAssetPath: File(
          'assets/quran/quran_index.json',
        ).readAsStringSync(),
        QuranRepository.mapAssetPath: File(
          'assets/quran/quran_ayah_map.json',
        ).readAsStringSync(),
        QuranRepository.textAssetPath: File(
          'assets/quran/uthmani.txt',
        ).readAsStringSync(),
      };

  final Map<String, String> _contents;
  final Set<String> failingPaths = <String>{};
  final Map<String, int> loadStringCounts = <String, int>{};
  Completer<void>? _gate;

  void hold() {
    _gate = Completer<void>();
  }

  void release() {
    final Completer<void>? pending = _gate;
    _gate = null;
    pending?.complete();
  }

  @override
  Future<ByteData> load(String key) async {
    final String? source = _contents[key];
    if (source == null) {
      throw Exception('missing test asset: $key');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(source)));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    loadStringCounts[key] = (loadStringCounts[key] ?? 0) + 1;
    final Completer<void>? pending = _gate;
    if (pending != null) {
      await pending.future;
    }
    if (failingPaths.contains(key)) {
      throw Exception('forced failure for $key');
    }
    final String? source = _contents[key];
    if (source == null) {
      throw Exception('missing test asset: $key');
    }
    return source;
  }
}

Future<void> _disposeTree(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

Future<void> _settleAsync(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 10));
  await tester.pumpAndSettle();
}

Future<void> _pumpSheet(
  WidgetTester tester,
  QuranData data, {
  required int page,
  SurahInfo? surahOverride,
  double fontSize = 24,
  double width = 360,
  double height = 560,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: AppStrings.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: width,
            height: height,
            child: QuranPageSheet(
              data: data,
              page: page,
              surahOverride: surahOverride,
              paletteIndex: 0,
              fontSize: fontSize,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpReader(
  WidgetTester tester, {
  required QuranRepository repository,
  AppState? state,
}) async {
  await tester.pumpWidget(
    AppScope(
      state: state ?? AppState(),
      child: MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppStrings.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: QuranReaderScreen(repository: repository),
      ),
    ),
  );
}

Future<AppState> _loadedState(Map<String, Object> preferences) async {
  SharedPreferences.setMockInitialValues(preferences);
  final AppState state = AppState();
  await state.load();
  return state;
}

List<List<String>> _renderedAyahTexts(WidgetTester tester) {
  final Iterable<Text> texts = tester
      .widgetList<Text>(
        find.byWidgetPredicate(
          (Widget widget) => widget is Text && widget.textSpan != null,
        ),
      )
      .toList();
  return <List<String>>[
    for (final Text text in texts)
      <String>[
        for (final InlineSpan span
            in (text.textSpan! as TextSpan).children ?? const <InlineSpan>[])
          if (span is TextSpan &&
              span.text != null &&
              span.text!.trim().isNotEmpty)
            span.text!,
      ],
  ];
}

Finder _ayahNumberKey(int surahNumber, int ayahNumber) {
  return find.byKey(
    ValueKey<String>('quran-ayah-number-$surahNumber-$ayahNumber'),
  );
}

Finder _keyPrefix(String prefix) {
  return find.byWidgetPredicate((Widget widget) {
    final Key? key = widget.key;
    return key is ValueKey<String> && key.value.startsWith(prefix);
  });
}

Finder _autoSpeedLabel(String value) {
  return find.text('سرعة القراءة ($value)');
}

const List<String> _legacyHeaderKeys = <String>[
  'quran-reader-header',
  'quran-header-subtitle',
    'quran-header-juz',
  'quran-header-type',
  'quran-header-ayah-count',
  'quran-header-hizb',
  'quran-header-page',
];

/// يتأكد من إزالة الهيدر الثابت القديم نهائيًا ومن عدم بقاء عبارة «صفحة رقم».
void _expectNoLegacyHeader(WidgetTester tester) {
  for (final String key in _legacyHeaderKeys) {
    expect(
      find.byKey(ValueKey<String>(key)),
      findsNothing,
      reason: 'legacy header key $key must be removed',
    );
  }
  expect(find.textContaining('صفحة رقم'), findsNothing);
  expect(find.textContaining('صفحة '), findsNothing);
}

String _headerText(WidgetTester tester, String key) {
  return tester.widget<Text>(find.byKey(ValueKey<String>(key))).data!;
}

void _expectFooterPage(WidgetTester tester, int page) {
  final Finder footer = find.byKey(
    ValueKey<String>('quran-page-number-$page'),
  );
  expect(footer, findsOneWidget);
  expect(tester.widget<Text>(footer).data, '- ${quranArabicDigits(page)} -');
}

void _expectSurahHeaderValues(
  WidgetTester tester,
  QuranData data,
  int surahNumber,
) {
  final SurahInfo surah = data.index.surahByNumber(surahNumber);
  final AyahLocation surahStart = data.ayahMap.locate(
    data.ayahMap.startOfSurah(surahNumber),
  );
  final String Function(int) digits = quranArabicDigits;
  expect(
    _headerText(tester, 'quran-surah-juz-$surahNumber'),
    'الجزء ${digits(surahStart.juz)}',
  );
  expect(
    _headerText(tester, 'quran-surah-name-$surahNumber'),
    'سورة ${surah.nameAr}',
  );
  expect(
    _headerText(tester, 'quran-surah-hizb-$surahNumber'),
    'الحزب ${digits(surahStart.hizb)}',
  );
  expect(
    _headerText(tester, 'quran-surah-type-$surahNumber'),
    surah.isMeccan ? 'مكية' : 'مدنية',
  );
  expect(
    _headerText(tester, 'quran-surah-meta-name-$surahNumber'),
    'سورة ${surah.nameAr}',
  );
  expect(
    _headerText(tester, 'quran-surah-ayah-count-$surahNumber'),
    'آياتها ${digits(surah.ayahCount)}',
  );
}

/// يتحقق من هيدري بداية السورة داخل الصفحة لكل سورة تبدأ في [page] ومن عدم
/// وجودهما لأي سورة مستمرة أو غير موجودة في الصفحة.
void _expectSurahHeaders(WidgetTester tester, QuranData data, int page) {
  final QuranPageContent content = data.pageContent(page);
  final Set<int> startedNumbers = <int>{
    for (final QuranPageSection section in content.sections)
      if (section.startsSurah) section.surahNumber,
  };
  final Finder pageFinder = find.byKey(ValueKey<String>('quran-page-$page'));
  final Finder scope = pageFinder.evaluate().isNotEmpty
      ? pageFinder
      : find.byType(QuranPageSheet);
  expect(scope, findsOneWidget);
  for (final int surahNumber in startedNumbers) {
    final Finder header = find.byKey(
      ValueKey<String>('quran-surah-header-$surahNumber'),
    );
    final Finder meta = find.byKey(
      ValueKey<String>('quran-surah-meta-$surahNumber'),
    );
    expect(meta, findsOneWidget, reason: 'page $page surah $surahNumber');
    expect(
      find.descendant(of: scope, matching: meta),
      findsOneWidget,
      reason: 'meta header must be inside page $page',
    );
    expect(_headerText(tester, 'quran-surah-meta-name-$surahNumber'), 'سورة ${data.index.surahByNumber(surahNumber).nameAr}');
  }
  for (int surahNumber = 1; surahNumber <= data.surahCount; surahNumber++) {
    if (startedNumbers.contains(surahNumber)) {
      continue;
    }
    expect(
      find.descendant(
        of: scope,
        matching: find.byKey(
          ValueKey<String>('quran-surah-meta-$surahNumber'),
        ),
      ),
      findsNothing,
      reason: 'page $page must not show meta header for continued surah $surahNumber',
    );
  }
  _expectNoLegacyHeader(tester);
}

void _expectReaderSurahHeader(
  WidgetTester tester,
  QuranData data,
  int surahNumber, {
  required int page,
}) {
  expect(find.byType(AppBar), findsOneWidget);
  expect(find.byKey(const ValueKey<String>('quran-header-background')), findsOneWidget);
  _expectNoLegacyHeader(tester);
  final Finder pageFinder = find.byKey(ValueKey<String>('quran-page-$page'));
  expect(pageFinder, findsOneWidget);
  // الهيدر العلوي مرة واحدة لسورة بداية الصفحة، والمستطيل الأخضر
  // للسورة المطلوبة لو بتبدأ في الصفحة (زي الناس في 604).
  final int headerSurahNumber = data.ayahMap
      .locate(data.ayahMap.startOfPage(page))
      .surahNumber;
  final Finder header = find.byKey(
    ValueKey<String>('quran-surah-header-$headerSurahNumber'),
  );
  final Finder meta = find.byKey(
    ValueKey<String>('quran-surah-meta-$surahNumber'),
  );
  expect(header, findsOneWidget);
  expect(meta, findsOneWidget);
  expect(find.descendant(of: pageFinder, matching: header), findsOneWidget);
  expect(find.descendant(of: pageFinder, matching: meta), findsOneWidget);
}

Finder _verticalList() {
  return find.byKey(const ValueKey<String>('quran-page-list-vertical'));
}

Finder _horizontalPageView() {
  return find.byKey(const ValueKey<String>('quran-page-view-horizontal'));
}

ScrollController _verticalController(WidgetTester tester) {
  final ListView view = tester.widget<ListView>(_verticalList());
  return view.controller!;
}

QuranVerticalPageLayout _verticalLayout(WidgetTester tester) {
  final Element element = tester.element(_verticalList());
  final QuranPageSheet sheet = tester.widget<QuranPageSheet>(
    find.byType(QuranPageSheet).first,
  );
  final Size viewport = tester.getSize(_verticalList());
  return quranVerticalPageLayoutFor(
    data: sheet.data,
    viewportWidth: viewport.width,
    viewportHeight: viewport.height,
    fontSize: sheet.fontSize,
    horizontalMargin: 8,
    verticalMargin: 6,
    baseStyle: DefaultTextStyle.of(element).style,
    textScaler: MediaQuery.textScalerOf(element),
    locale: Localizations.maybeLocaleOf(element),
    textHeightBehavior:
        DefaultTextStyle.of(element).textHeightBehavior ??
        DefaultTextHeightBehavior.maybeOf(element),
    boldText: MediaQuery.boldTextOf(element),
    lineHeightScaleFactor:
        MediaQuery.maybeLineHeightScaleFactorOverrideOf(element),
    letterSpacing: MediaQuery.maybeLetterSpacingOverrideOf(element),
    wordSpacing: MediaQuery.maybeWordSpacingOverrideOf(element),
  );
}

double _renderedAyahFontSize(WidgetTester tester) {
  final Iterable<Text> texts = tester.widgetList<Text>(
    find.byWidgetPredicate(
      (Widget widget) => widget is Text && widget.textSpan != null,
    ),
  );
  expect(texts, isNotEmpty);
  return texts.first.style!.fontSize!;
}

String _surahNameForPage(QuranData data, int page) {
  final int surahNumber = data.ayahMap
      .locate(data.ayahMap.startOfPage(page))
      .surahNumber;
  return data.index.surahByNumber(surahNumber).nameAr;
}

PageController _horizontalController(WidgetTester tester) {
  final PageView view = tester.widget<PageView>(_horizontalPageView());
  return view.controller!;
}

String _headerTitleText(WidgetTester tester) {
  // في الفهرس العنوان بمفتاح quran-header-title، وفي القراءة اسم
  // السورة داخل كبسولة quran-header-surah-pill.
  final Finder pill = find.byKey(
    const ValueKey<String>('quran-header-surah-pill'),
  );
  if (pill.evaluate().isNotEmpty) {
    return _headerText(tester, 'quran-header-surah-pill');
  }
  return _headerText(tester, 'quran-header-title');
}

void _expectDisplayedPage(
  WidgetTester tester, {
  required String surahName,
  required int page,
}) {
  final Finder pageFinder = find.byKey(ValueKey<String>('quran-page-$page'));
  expect(pageFinder, findsOneWidget);
  final QuranPageSheet sheet = tester.widget<QuranPageSheet>(pageFinder);
  expect(sheet.page, page);
  final Finder footer = find.byKey(
    ValueKey<String>('quran-page-number-$page'),
  );
  expect(footer, findsOneWidget);
  expect(tester.widget<Text>(footer).data, '- ${quranArabicDigits(page)} -');
  expect(
    find.descendant(of: pageFinder, matching: footer),
    findsOneWidget,
  );
  _expectNoLegacyHeader(tester);
  final QuranData pageData = sheet.data;
  int? surahNumber;
  for (int number = 1; number <= pageData.surahCount; number++) {
    if (pageData.index.surahByNumber(number).nameAr == surahName) {
      surahNumber = number;
      break;
    }
  }
  expect(surahNumber, isNotNull, reason: 'unknown surah $surahName');
  final bool startsPage = pageData.pageContent(page).sections.any(
    (QuranPageSection section) =>
        section.startsSurah && section.surahNumber == surahNumber,
  );
  final int headerSurahNumber = pageData.ayahMap
      .locate(pageData.ayahMap.startOfPage(page))
      .surahNumber;
  expect(
    find.descendant(
      of: pageFinder,
      matching: find.byKey(
        ValueKey<String>('quran-surah-header-$headerSurahNumber'),
      ),
    ),
    findsOneWidget,
  );
  if (startsPage) {
    expect(
      find.descendant(
        of: pageFinder,
        matching: find.byKey(
          ValueKey<String>('quran-surah-meta-$surahNumber'),
        ),
      ),
      findsOneWidget,
    );
  }
}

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

Future<void> _selectSurahFromReadingIndex(
  WidgetTester tester,
  String surahName,
) async {
  await tester.tap(find.byTooltip('فهرس القرآن الكريم'));
  await tester.pumpAndSettle();
  await _selectSurahFromIndex(tester, surahName);
}

Future<void> _openPageFromIndexSheet(
  WidgetTester tester,
  int page,
) async {
  await tester.tap(find.byTooltip('فهرس القرآن الكريم'));
  await tester.pumpAndSettle();
  await tester.tap(
    find.widgetWithText(Tab, 'الانتقال إلى صفحة'),
  );
  await tester.pumpAndSettle();
  final Finder field = find.byWidgetPredicate(
    (Widget widget) =>
        widget is TextField &&
        widget.decoration?.labelText == 'الانتقال إلى صفحة',
  );
  expect(field, findsOneWidget);
  await tester.enterText(field, '$page');
  await tester.pump();
  await tester.tap(find.widgetWithText(FilledButton, 'انتقال'));
  await tester.pumpAndSettle();
}

void main() {
  late QuranData data;

  setUpAll(() async {
    final QuranRepository repository = QuranRepository(
      bundle: _FileAssetBundle(),
    );
    data = await repository.load();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('QuranPageSheet content', () {
    testWidgets(
      'Fatiha page 1 shows the numbered literal basmala and ayat 2-7 with inline surah headers',
      (WidgetTester tester) async {
        final QuranPageContent content = data.pageContent(1);
        expect(content.ayahCount, 7);
        await _pumpSheet(tester, data, page: 1);

        _expectSurahHeaders(tester, data, 1);
        // الهيدر العلوي ومستطيل بداية السورة، وكلاهما «سورة الفاتحة».
        expect(find.text('سورة الفاتحة'), findsNWidgets(2));
        expect(find.text('الفاتحة'), findsNothing);
        expect(find.text('مكية'), findsOneWidget);
        expect(find.text('آياتها ٧'), findsOneWidget);
        expect(find.textContaining('غير مضمّن'), findsNothing);
        expect(find.byIcon(Icons.menu_book_rounded), findsNothing);

        const String basmala = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';
        expect(content.ayahs.first.text, basmala);
        final Finder basmalaText = find.byKey(
          const ValueKey<String>('quran-basmala-text-1-1'),
        );
        expect(basmalaText, findsOneWidget);
        expect(tester.widget<Text>(basmalaText).data, basmala);
        expect(find.text(basmala), findsOneWidget);

        final List<List<String>> rendered = _renderedAyahTexts(tester);
        expect(rendered.length, 1);
        expect(rendered.single, <String>[
          for (final QuranAyah ayah in content.ayahs.skip(1)) ayah.text,
        ]);
        expect(rendered.single, isNot(contains(basmala)));
        for (int ayah = 1; ayah <= 7; ayah++) {
          expect(_ayahNumberKey(1, ayah), findsOneWidget);
        }
        expect(
          find.descendant(of: _ayahNumberKey(1, 1), matching: find.text('١')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: _ayahNumberKey(1, 7), matching: find.text('٧')),
          findsOneWidget,
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('quran-page-number-1')),
              )
              .data,
          '- ١ -',
        );

        await _disposeTree(tester);
      },
    );

    testWidgets(
      'Baqarah page 2 separates the basmala from «الٓمٓ» and shows inline surah headers',
      (WidgetTester tester) async {
        final QuranPageContent content = data.pageContent(2);
        final QuranAyah firstAyah = content.ayahs.first;
        const String basmala = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';
        const String maddLetters = 'الٓمٓ';
        expect(firstAyah.text, '$basmala $maddLetters');

        await _pumpSheet(tester, data, page: 2);

        _expectSurahHeaders(tester, data, 2);
        expect(find.text('سورة البقرة'), findsNWidgets(2));
        expect(find.text('مدنية'), findsOneWidget);
        expect(find.text('آياتها ٢٨٦'), findsOneWidget);
        expect(find.text('الجزء ١'), findsOneWidget);
        expect(find.text('الحزب ١'), findsOneWidget);
        final Finder basmalaText = find.byKey(
          const ValueKey<String>('quran-basmala-text-2'),
        );
        expect(basmalaText, findsOneWidget);
        expect(tester.widget<Text>(basmalaText).data, basmala);
        expect(find.text(basmala), findsOneWidget);

        final List<List<String>> rendered = _renderedAyahTexts(tester);
        expect(rendered.length, 1);
        expect(rendered.single.first, maddLetters);
        expect(rendered.single.first, isNot('الم'));
        expect(rendered.single.first.startsWith(basmala), isFalse);
        expect(rendered.single, <String>[
          maddLetters,
          for (final QuranAyah ayah in content.ayahs.skip(1)) ayah.text,
        ]);
        expect('$basmala ${rendered.single.first}', firstAyah.text);
        for (final QuranAyah ayah in content.ayahs) {
          expect(_ayahNumberKey(2, ayah.ayahNumber), findsOneWidget);
        }

        await _disposeTree(tester);
      },
    );

    testWidgets(
      'Al Imran page 50 and An-Nisa page 77 start with the basmala only',
      (WidgetTester tester) async {
        const String basmala = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';
        const String maddLetters = 'الٓمٓ';
        final Map<int, ({int surah, String name, String firstText})> cases =
            <int, ({int surah, String name, String firstText})>{
              50: (surah: 3, name: 'آل عمران', firstText: maddLetters),
              77: (
                surah: 4,
                name: 'النساء',
                firstText: data.text
                    .ayahText(data.ayahMap.startOfSurah(4))
                    .substring(basmala.length + 1),
              ),
            };
        for (final MapEntry<int, ({int surah, String name, String firstText})>
            entry in cases.entries) {
          final int page = entry.key;
          final QuranPageContent content = data.pageContent(page);
          final QuranAyah firstAyah = content.ayahs.first;
          expect(firstAyah.surahNumber, entry.value.surah);
          expect(firstAyah.ayahNumber, 1);
          expect(firstAyah.text, startsWith('$basmala '));

          await _pumpSheet(tester, data, page: page);

          _expectSurahHeaders(tester, data, page);
          expect(
            find.text('سورة ${entry.value.name}'),
            findsNWidgets(2),
          );
          expect(find.text(entry.value.name), findsNothing);
          expect(
            tester
                .widget<Text>(
                  find.byKey(
                    ValueKey<String>('quran-basmala-text-${entry.value.surah}'),
                  ),
                )
                .data,
            basmala,
          );
          final List<List<String>> rendered = _renderedAyahTexts(tester);
          expect(rendered.length, 1);
          expect(rendered.single.first, entry.value.firstText);
          if (page == 50) {
            expect(rendered.single.first, maddLetters);
            expect(firstAyah.text, '$basmala $maddLetters');
            expect(firstAyah.juz, 3);
            expect(firstAyah.hizb, 5);
          } else {
            expect(rendered.single.first.startsWith(basmala), isFalse);
            expect(firstAyah.juz, 4);
            expect(firstAyah.hizb, 8);
          }
          expect(
            '${basmala} ${rendered.single.first}',
            firstAyah.text,
          );
          for (final QuranAyah ayah in content.ayahs) {
            expect(
              _ayahNumberKey(entry.value.surah, ayah.ayahNumber),
              findsOneWidget,
            );
          }
          await _disposeTree(tester);
        }
      },
    );

    testWidgets(
      'mid-surah page 62 shows page header without surah metadata',
      (WidgetTester tester) async {
        final QuranPageContent content = data.pageContent(62);
        await _pumpSheet(tester, data, page: 62);

        expect(_keyPrefix('quran-surah-header-'), findsOneWidget);
        expect(_keyPrefix('quran-surah-meta-'), findsNothing);
        expect(_keyPrefix('quran-basmala-text-'), findsNothing);
        expect(find.text('سورة آل عمران'), findsOneWidget);
        expect(find.text('الجزء ٣'), findsOneWidget);
        expect(find.text('الحزب ٦'), findsOneWidget);

        final List<List<String>> rendered = _renderedAyahTexts(tester);
        expect(rendered.length, 1);
        expect(rendered.single, <String>[
          for (final QuranAyah ayah in content.ayahs) ayah.text,
        ]);
        for (final QuranAyah ayah in content.ayahs) {
          expect(_ayahNumberKey(3, ayah.ayahNumber), findsOneWidget);
        }
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('quran-page-number-62')),
              )
              .data,
          '- ٦٢ -',
        );

        await _disposeTree(tester);
      },
    );

    testWidgets(
      'page 604 displays all three surahs and all 15 ayat with inline surah headers',
      (WidgetTester tester) async {
        final QuranPageContent content = data.pageContent(604);
        expect(content.surahNumbers, <int>[112, 113, 114]);
        expect(content.sections.length, 3);
        expect(content.ayahCount, 15);
        const String basmala = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';

        await _pumpSheet(tester, data, page: 604);

        _expectSurahHeaders(tester, data, 604);
        expect(_keyPrefix('quran-basmala-text-'), findsNWidgets(3));
        expect(find.text(basmala), findsNWidgets(3));
        expect(find.text('سورة الإخلاص'), findsNWidgets(2));
        expect(find.text('سورة الفلق'), findsOneWidget);
        expect(find.text('سورة الناس'), findsOneWidget);
        expect(find.text('آياتها ٤'), findsOneWidget);
        expect(find.text('آياتها ٥'), findsOneWidget);
        expect(find.text('آياتها ٦'), findsOneWidget);
        expect(find.text('الجزء ٣٠'), findsOneWidget);
        expect(find.text('الحزب ٦٠'), findsOneWidget);

        final List<List<String>> rendered = _renderedAyahTexts(tester);
        expect(rendered.length, 3);
        for (int i = 0; i < content.sections.length; i++) {
          final QuranPageSection section = content.sections[i];
          final QuranAyah firstAyah = section.ayahs.first;
          final Finder basmalaText = find.byKey(
            ValueKey<String>('quran-basmala-text-${section.surahNumber}'),
          );
          expect(tester.widget<Text>(basmalaText).data, basmala);
          expect(rendered[i], <String>[
            firstAyah.text.substring(basmala.length + 1),
            for (final QuranAyah ayah in section.ayahs.skip(1)) ayah.text,
          ]);
          expect('$basmala ${rendered[i].first}', firstAyah.text);
          for (final QuranAyah ayah in section.ayahs) {
            expect(
              _ayahNumberKey(ayah.surahNumber, ayah.ayahNumber),
              findsOneWidget,
            );
          }
        }
        expect(find.byKey(const ValueKey<String>('quran-page-number-604')), findsOneWidget);

        await _disposeTree(tester);
      },
    );

    testWidgets(
      'shared-page override keeps the whole page 604 content visible with all inline headers',
      (WidgetTester tester) async {
        await _pumpSheet(
          tester,
          data,
          page: 604,
          surahOverride: data.index.surahByNumber(114),
        );

        expect(
          tester.widget<QuranPageSheet>(find.byType(QuranPageSheet)).surahOverride?.number,
          114,
        );
        _expectSurahHeaders(tester, data, 604);
        expect(find.text('سورة الإخلاص'), findsNWidgets(2));
        expect(find.text('سورة الفلق'), findsOneWidget);
        expect(find.text('سورة الناس'), findsOneWidget);

        final List<List<String>> rendered = _renderedAyahTexts(tester);
        expect(rendered.length, 3);
        expect(
          rendered[0].first,
          data.pageContent(604).sections[0].ayahs.first.text.substring(
            'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ'.length + 1,
          ),
        );
        expect(
          rendered[1].last,
          data.pageContent(604).sections[1].ayahs.last.text,
        );
        expect(
          rendered[2].last,
          data.pageContent(604).sections[2].ayahs.last.text,
        );
        for (final QuranPageSection section in data.pageContent(604).sections) {
          for (final QuranAyah ayah in section.ayahs) {
            expect(
              _ayahNumberKey(ayah.surahNumber, ayah.ayahNumber),
              findsOneWidget,
            );
          }
        }

        await _disposeTree(tester);
      },
    );

    testWidgets('page 603 shows its three surahs ayat without inline headers', (
      WidgetTester tester,
    ) async {
      final QuranPageContent content = data.pageContent(603);
      expect(content.surahNumbers, <int>[109, 110, 111]);
      await _pumpSheet(tester, data, page: 603);

      _expectSurahHeaders(tester, data, 603);
      // الكافرون في الهيدر العلوي ومستطيلها، والنصر والمسد في مستطيليهما.
      expect(find.text('سورة الكافرون'), findsNWidgets(2));
      expect(find.text('سورة النصر'), findsOneWidget);
      expect(find.text('سورة المسد'), findsOneWidget);
      expect(find.text('الكافرون'), findsNothing);
      expect(find.text('النصر'), findsNothing);
      expect(find.text('المسد'), findsNothing);
      expect(find.text('الإخلاص'), findsNothing);
      expect(find.text('الناس'), findsNothing);
      expect(find.text('آياتها ٦'), findsOneWidget);
      expect(find.text('آياتها ٣'), findsOneWidget);
      expect(find.text('آياتها ٥'), findsOneWidget);

      final List<List<String>> rendered = _renderedAyahTexts(tester);
      expect(rendered.length, 3);
      for (int i = 0; i < content.sections.length; i++) {
        final QuranPageSection section = content.sections[i];
        expect(rendered[i].length, section.ayahs.length);
        for (final QuranAyah ayah in section.ayahs) {
          expect(
            _ayahNumberKey(ayah.surahNumber, ayah.ayahNumber),
            findsOneWidget,
          );
        }
      }
      expect(_ayahNumberKey(112, 1), findsNothing);

      await _disposeTree(tester);
    });

    testWidgets(
      'transition page 106 shows the basmala only for the new surah',
      (WidgetTester tester) async {
        final QuranPageContent content = data.pageContent(106);
        expect(content.sections.length, 2);
        expect(content.sections[0].surahNumber, 4);
        expect(content.sections[0].startsSurah, isFalse);
        expect(content.sections[1].surahNumber, 5);
        expect(content.sections[1].startsSurah, isTrue);
        const String basmala = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';

        await _pumpSheet(tester, data, page: 106);

        _expectSurahHeaders(tester, data, 106);
        expect(_keyPrefix('quran-basmala-text-'), findsOneWidget);
        // النساء سورة مستمرة من الصفحة السابقة فلا هيدر لها، والمائدة تبدأ هنا.
        expect(find.text('سورة النساء'), findsOneWidget);
        expect(find.text('سورة المائدة'), findsOneWidget);
        expect(find.text('الجزء ٦'), findsOneWidget);
        expect(find.text('الحزب ١١'), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('quran-surah-header-4')), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('quran-surah-meta-5')), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('quran-basmala-text-4')),
          findsNothing,
        );
        final QuranAyah firstNew = content.sections[1].ayahs.first;
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('quran-basmala-text-5')),
              )
              .data,
          basmala,
        );

        final List<List<String>> rendered = _renderedAyahTexts(tester);
        expect(rendered.length, 2);
        expect(rendered[0].single, content.sections[0].ayahs.single.text);
        expect(rendered[1].first, firstNew.text.substring(basmala.length + 1));
        for (final QuranAyah ayah in content.ayahs) {
          expect(
            _ayahNumberKey(ayah.surahNumber, ayah.ayahNumber),
            findsOneWidget,
          );
        }

        await _disposeTree(tester);
      },
    );

    testWidgets(
      'pages 587 and 588 follow the map basmala boundaries and headers only for surah starts',
      (WidgetTester tester) async {
        await _pumpSheet(tester, data, page: 587);
        _expectSurahHeaders(tester, data, 587);
        expect(_keyPrefix('quran-basmala-text-'), findsNWidgets(2));
        expect(
          find.byKey(const ValueKey<String>('quran-basmala-text-82')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('quran-basmala-text-83')),
          findsOneWidget,
        );
        expect(find.text('سورة الانفطار'), findsNWidgets(2));
        expect(find.text('سورة المطففين'), findsOneWidget);

        await _pumpSheet(tester, data, page: 588);
        _expectSurahHeaders(tester, data, 588);
        expect(_keyPrefix('quran-basmala-text-'), findsNothing);
        expect(find.text('سورة المطففين'), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('quran-surah-header-83')), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('quran-surah-meta-83')), findsNothing);
        final QuranPageContent page588 = data.pageContent(588);
        expect(page588.sections.length, 1);
        expect(page588.sections.single.surahNumber, 83);
        expect(page588.sections.single.startsSurah, isFalse);
        for (final QuranAyah ayah in page588.ayahs) {
          expect(
            _ayahNumberKey(83, ayah.ayahNumber),
            findsOneWidget,
          );
        }

        await _disposeTree(tester);
      },
    );

    testWidgets(
      'At-Tin and Al-Qadr pages show the literal variant basmala without normalization',
      (WidgetTester tester) async {
        const String canonical = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';
        final String variant =
            '${canonical.substring(0, 1)}\u0651${canonical.substring(1)}';
        expect(variant, isNot(canonical));
        expect(variant.codeUnitAt(1), 0x0651);

        final Map<int, ({int surah, String name, int ayahCount})> pages =
            <int, ({int surah, String name, int ayahCount})>{
              597: (surah: 95, name: 'التين', ayahCount: 27),
              598: (surah: 97, name: 'القدر', ayahCount: 12),
            };
        for (final MapEntry<int, ({int surah, String name, int ayahCount})>
            entry in pages.entries) {
          final int page = entry.key;
          final int targetSurah = entry.value.surah;
          final QuranPageContent content = data.pageContent(page);
          expect(content.sections.length, 2);
          expect(content.sections.first.surahNumber, targetSurah);
          expect(content.sections.every((QuranPageSection s) => s.startsSurah), isTrue);
          expect(content.ayahCount, entry.value.ayahCount);
          final QuranAyah firstAyah = content.ayahs.first;
          expect(firstAyah.surahNumber, targetSurah);
          expect(firstAyah.ayahNumber, 1);
          expect(firstAyah.text, startsWith('$variant '));

          await _pumpSheet(tester, data, page: page);

          _expectSurahHeaders(tester, data, page);
          expect(_keyPrefix('quran-basmala-text-'), findsNWidgets(2));
          expect(find.text(variant), findsOneWidget);
          expect(find.text(canonical), findsOneWidget);
          final List<List<String>> rendered = _renderedAyahTexts(tester);
          expect(rendered.length, 2);
          for (int index = 0; index < content.sections.length; index++) {
            final QuranPageSection section = content.sections[index];
            final QuranAyah sectionFirst = section.ayahs.first;
            final String expectedBasmala =
                section.surahNumber == 95 || section.surahNumber == 97
                ? variant
                : canonical;
            final SurahInfo sectionSurah = data.index.surahByNumber(
              section.surahNumber,
            );
            expect(find.text(sectionSurah.nameAr), findsNothing);
            // أول سورة في الصفحة في الهيدر العلوي ومستطيلها،
            // والتانية في مستطيلها بس.
            expect(
              find.text('سورة ${sectionSurah.nameAr}'),
              index == 0 ? findsNWidgets(2) : findsOneWidget,
            );
            expect(sectionFirst.text, startsWith('$expectedBasmala '));
            final Finder basmalaText = find.byKey(
              ValueKey<String>('quran-basmala-text-${section.surahNumber}'),
            );
            expect(basmalaText, findsOneWidget);
            expect(tester.widget<Text>(basmalaText).data, expectedBasmala);
            expect(
              rendered[index].first,
              sectionFirst.text.substring(expectedBasmala.length + 1),
            );
            expect(
              '$expectedBasmala ${rendered[index].first}',
              sectionFirst.text,
            );
            for (final QuranAyah ayah in section.ayahs) {
              expect(
                _ayahNumberKey(section.surahNumber, ayah.ayahNumber),
                findsOneWidget,
              );
            }
          }
          await _disposeTree(tester);
        }
      },
    );

    testWidgets(
      'long pages and large fonts keep the requested size, expand fully and scroll internally when height is bounded',
      (WidgetTester tester) async {
        final List<({int page, double width, double height, double fontSize})>
            cases =
            <({int page, double width, double height, double fontSize})>[
              (page: 585, width: 360, height: 560, fontSize: 24),
              (page: 585, width: 320, height: 480, fontSize: 36),
              (page: 604, width: 320, height: 480, fontSize: 36),
            ];
        for (final ({int page, double width, double height, double fontSize})
            testCase in cases) {
          await _pumpSheet(
            tester,
            data,
            page: testCase.page,
            width: testCase.width,
            height: testCase.height,
            fontSize: testCase.fontSize,
          );
          expect(tester.takeException(), isNull);

          final Iterable<Text> richTexts = tester.widgetList<Text>(
            find.byWidgetPredicate(
              (Widget widget) => widget is Text && widget.textSpan != null,
            ),
          );
          expect(richTexts, isNotEmpty);
          for (final Text text in richTexts) {
            expect(text.style?.fontSize, closeTo(testCase.fontSize, 0.001));
          }

          final Finder scroll = find.byKey(
            ValueKey<String>('quran-page-scroll-${testCase.page}'),
          );
          expect(scroll, findsOneWidget);
          final Finder content = find.byKey(
            ValueKey<String>('quran-page-content-${testCase.page}'),
          );
          expect(content, findsOneWidget);
          final Rect sheetRect = tester.getRect(find.byType(QuranPageSheet));
          final double naturalContentHeight =
              measureQuranPageHeight(
                data: data,
                page: testCase.page,
                contentWidth: quranPageContentWidthFor(
                  math.min(
                    math.max(0, testCase.width - 16),
                    560.0,
                  ),
                ),
                fontSize: testCase.fontSize,
                baseStyle: DefaultTextStyle.of(
                  tester.element(content),
                ).style,
                textScaler: MediaQuery.textScalerOf(
                  tester.element(content),
                ),
                locale: Localizations.maybeLocaleOf(
                  tester.element(content),
                ),
                textHeightBehavior:
                    DefaultTextStyle.of(
                      tester.element(content),
                    ).textHeightBehavior ??
                    DefaultTextHeightBehavior.maybeOf(
                      tester.element(content),
                    ),
              );
          expect(
            naturalContentHeight,
            greaterThan(tester.getSize(scroll).height),
          );

          final QuranPageContent pageContent = data.pageContent(testCase.page);
          for (final QuranAyah ayah in pageContent.ayahs) {
            final Finder badge = _ayahNumberKey(
              ayah.surahNumber,
              ayah.ayahNumber,
            );
            expect(badge, findsOneWidget);
            final Rect badgeRect = tester.getRect(badge);
            expect(badgeRect.left, greaterThanOrEqualTo(sheetRect.left - 0.5));
            expect(
              badgeRect.right,
              lessThanOrEqualTo(sheetRect.right + 0.5),
            );
          }

          final Finder footer = find.byKey(
            ValueKey<String>('quran-page-number-${testCase.page}'),
          );
          expect(footer, findsOneWidget);
          final Rect footerBefore = tester.getRect(footer);
          expect(
            footerBefore.bottom,
            greaterThan(sheetRect.bottom - 0.5),
            reason: 'footer should be below the bounded viewport before scrolling',
          );

          final Finder innerScrollable = find.descendant(
            of: scroll,
            matching: find.byType(Scrollable),
          );
          expect(innerScrollable, findsOneWidget);
          await tester.scrollUntilVisible(
            footer,
            300,
            scrollable: innerScrollable,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final Rect footerAfter = tester.getRect(footer);
          final Rect sheetRectAfter = tester.getRect(find.byType(QuranPageSheet));
          expect(
            footerAfter.top,
            greaterThanOrEqualTo(sheetRectAfter.top - 0.5),
          );
          expect(
            footerAfter.bottom,
            lessThanOrEqualTo(sheetRectAfter.bottom + 0.5),
          );
          await _disposeTree(tester);
        }
      },
    );

    test(
      'font size is never shrunk automatically for long content',
      () {
        final double pageWidth = math.min(360 - 16, 560.0);
        final double contentWidth = quranPageContentWidthFor(pageWidth);
        const double requestedFontSize = 24;
        expect(
          resolveQuranEffectiveFontSize(
            data: data,
            contentWidth: contentWidth,
            contentHeight: 100,
            requestedFontSize: requestedFontSize,
          ),
          requestedFontSize,
        );
        final double height18 = measureQuranPagePaperHeight(
          data: data,
          page: 585,
          pageWidth: pageWidth,
          fontSize: 18,
        );
        final double height24 = measureQuranPagePaperHeight(
          data: data,
          page: 585,
          pageWidth: pageWidth,
          fontSize: 24,
        );
        final double height36 = measureQuranPagePaperHeight(
          data: data,
          page: 585,
          pageWidth: pageWidth,
          fontSize: 36,
        );
        expect(height24, greaterThan(560));
        expect(height24, greaterThan(height18));
        expect(height36, greaterThan(height24));
      },
    );

    test(
      'basmala splitting preserves every surah opening literally without duplicates',
      () {
        final String canonical = data.text.ayahText(1);
        final String variant =
            '${canonical.substring(0, 1)}\u0651${canonical.substring(1)}';
        int basmalaSurahs = 0;
        for (int surah = 1; surah <= data.surahCount; surah++) {
          final String original = data.text.ayahText(
            data.ayahMap.startOfSurah(surah),
          );
          final QuranBasmalaSplit split = splitQuranOpeningBasmala(
            startsSurah: true,
            firstAyahText: original,
            canonicalBasmala: canonical,
          );
          if (surah == 9) {
            expect(split.hasBasmala, isFalse, reason: 'surah 9 has no basmala');
            expect(split.basmalaIsAyah, isFalse);
            expect(split.firstAyahText, original);
            continue;
          }
          basmalaSurahs++;
          expect(split.hasBasmala, isTrue, reason: 'surah $surah');
          final String leading = split.leadingBasmala!;
          if (surah == 1) {
            expect(split.basmalaIsAyah, isTrue);
            expect(leading, original);
            expect(split.firstAyahText, isEmpty);
          } else {
            expect(split.basmalaIsAyah, isFalse, reason: 'surah $surah');
            expect(
              original,
              startsWith('$leading '),
              reason: 'surah $surah',
            );
            expect(
              split.firstAyahText,
              original.substring(leading.length + 1),
              reason: 'surah $surah',
            );
            expect(
              '$leading ${split.firstAyahText}',
              original,
              reason: 'surah $surah must reconstruct verbatim',
            );
            if (surah == 95 || surah == 97) {
              expect(leading, variant, reason: 'surah $surah variant');
            } else {
              expect(leading, canonical, reason: 'surah $surah');
            }
          }
        }
        expect(basmalaSurahs, 113);
      },
    );

    test(
      'basmala splitting does nothing for continuation sections',
      () {
        const String canonical = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';
        const String text = '$canonical الم';
        final QuranBasmalaSplit split = splitQuranOpeningBasmala(
          startsSurah: false,
          firstAyahText: text,
          canonicalBasmala: canonical,
        );
        expect(split.hasBasmala, isFalse);
        expect(split.firstAyahText, text);
      },
    );
  });

  group('QuranReaderScreen repository wiring and entry', () {
    testWidgets(
      'entry shows the surah index first, then selects correct start pages',
      (WidgetTester tester) async {
        final QuranRepository repository = QuranRepository(
          bundle: _FileAssetBundle(),
        );
        await _pumpReader(tester, repository: repository);
        await _settleAsync(tester);

        expect(find.byType(QuranIndexView), findsOneWidget);
        expect(find.byType(QuranPageSheet), findsNothing);
        expect(_headerTitleText(tester), 'فهرس القرآن الكريم');
        expect(find.text('السور'), findsOneWidget);
        expect(find.text('الأجزاء'), findsOneWidget);
        expect(find.text('الانتقال إلى صفحة'), findsOneWidget);

        await _selectSurahFromIndex(tester, 'البقرة');
        expect(find.byType(QuranIndexView), findsNothing);
        _expectDisplayedPage(tester, surahName: 'البقرة', page: 2);
        _expectReaderSurahHeader(tester, data, 2, page: 2);
        final List<List<String>> pageTwoText = _renderedAyahTexts(tester);
        expect(pageTwoText.single.first, 'الٓمٓ');
        expect(find.byKey(const ValueKey<String>('quran-basmala-text-2')), findsOneWidget);

        await _selectSurahFromReadingIndex(tester, 'آل عمران');
        _expectDisplayedPage(tester, surahName: 'آل عمران', page: 50);
        _expectReaderSurahHeader(tester, data, 3, page: 50);
        expect(find.text('سورة البقرة'), findsNothing);

        await _selectSurahFromReadingIndex(tester, 'النساء');
        _expectDisplayedPage(tester, surahName: 'النساء', page: 77);
        _expectReaderSurahHeader(tester, data, 4, page: 77);
        expect(find.text('سورة آل عمران'), findsNothing);
        expect(tester.takeException(), isNull);

        await _disposeTree(tester);
      },
    );

    testWidgets('shows loading state until repository data is ready', (
      WidgetTester tester,
    ) async {
      final _FileAssetBundle bundle = _FileAssetBundle()..hold();
      final QuranRepository repository = QuranRepository(bundle: bundle);
      await _pumpReader(tester, repository: repository);
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('جارٍ تحميل بيانات المصحف…'), findsOneWidget);
      expect(find.byType(QuranIndexView), findsNothing);
      expect(find.byType(QuranPageSheet), findsNothing);

      bundle.release();
      await _settleAsync(tester);

      expect(find.byType(QuranIndexView), findsOneWidget);
      expect(find.byType(QuranPageSheet), findsNothing);
      expect(find.text('جارٍ تحميل بيانات المصحف…'), findsNothing);
      expect(bundle.loadStringCounts[QuranRepository.indexAssetPath], 1);
      expect(bundle.loadStringCounts[QuranRepository.mapAssetPath], 1);
      expect(bundle.loadStringCounts[QuranRepository.textAssetPath], 1);

      await _selectSurahFromIndex(tester, 'الفاتحة');
      expect(find.byType(QuranIndexView), findsNothing);
      expect(find.byType(QuranPageSheet), findsOneWidget);
      _expectDisplayedPage(tester, surahName: 'الفاتحة', page: 1);
      final List<String> pageText = _renderedAyahTexts(tester).expand(
        (List<String> texts) => texts,
      ).toList();
      expect(pageText.first, data.text.ayahText(2));
      expect(find.text(data.text.ayahText(1)), findsOneWidget);
      expect(bundle.loadStringCounts[QuranRepository.indexAssetPath], 1);
      expect(bundle.loadStringCounts[QuranRepository.mapAssetPath], 1);
      expect(bundle.loadStringCounts[QuranRepository.textAssetPath], 1);

      await _disposeTree(tester);
    });

    testWidgets('shows an understandable error and retries successfully', (
      WidgetTester tester,
    ) async {
      final _FileAssetBundle bundle = _FileAssetBundle();
      bundle.failingPaths.add(QuranRepository.mapAssetPath);
      final QuranRepository repository = QuranRepository(bundle: bundle);
      await _pumpReader(tester, repository: repository);
      await _settleAsync(tester);

      expect(find.text('تعذر تحميل بيانات المصحف.'), findsOneWidget);
      expect(find.textContaining(QuranRepository.mapAssetPath), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
      expect(find.byType(QuranIndexView), findsNothing);
      expect(find.byType(QuranPageSheet), findsNothing);

      bundle.failingPaths.clear();
      await tester.tap(find.text('إعادة المحاولة'));
      await _settleAsync(tester);

      expect(find.text('تعذر تحميل بيانات المصحف.'), findsNothing);
      expect(find.byType(QuranIndexView), findsOneWidget);
      expect(find.byType(QuranPageSheet), findsNothing);
      expect(bundle.loadStringCounts[QuranRepository.mapAssetPath], 2);

      await _selectSurahFromIndex(tester, 'البقرة');
      expect(find.byType(QuranPageSheet), findsOneWidget);
      _expectDisplayedPage(tester, surahName: 'البقرة', page: 2);
      expect(_renderedAyahTexts(tester).single.first, 'الٓمٓ');
      expect(bundle.loadStringCounts[QuranRepository.mapAssetPath], 2);

      await _disposeTree(tester);
    });

    testWidgets(
      'selecting a shared-page surah renders full page 604 and clears on navigation',
      (WidgetTester tester) async {
        final QuranRepository repository = QuranRepository(
          bundle: _FileAssetBundle(),
        );
        await _pumpReader(tester, repository: repository);
        await _settleAsync(tester);

        await _selectSurahFromIndex(tester, 'الناس');

        _expectDisplayedPage(tester, surahName: 'الناس', page: 604);
        _expectReaderSurahHeader(tester, data, 114, page: 604);
        _expectSurahHeaders(tester, data, 604);
        final Finder page604 = find.byKey(
          const ValueKey<String>('quran-page-604'),
        );
        expect(page604, findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('quran-page-603')),
          findsNothing,
        );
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
        expect(
          find.byKey(const ValueKey<String>('quran-page-number-604')),
          findsOneWidget,
        );
        for (final QuranPageSection section in data.pageContent(604).sections) {
          for (final QuranAyah ayah in section.ayahs) {
            expect(
              _ayahNumberKey(ayah.surahNumber, ayah.ayahNumber),
              findsOneWidget,
            );
          }
        }
        final List<String> pageText = _renderedAyahTexts(tester).expand(
          (List<String> texts) => texts,
        ).toList();
        final QuranPageContent content604 = data.pageContent(604);
        expect(
          pageText.first,
          content604.sections[0].ayahs.first.text.substring(
            'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ'.length + 1,
          ),
        );
        expect(pageText.last, content604.sections[2].ayahs.last.text);
        expect(tester.takeException(), isNull);

        // السحب من منطقة القراءة إلى الصفحة السابقة 603 يزيل اختيار «الناس».
        // سحبة كبيرة لأن اختيار «الناس» بينزل عند بداية السورة جوه
        // الصفحة 604 الطويلة، والسحبة الصغيرة بتفضل جواها.
        await tester.dragFrom(const Offset(20, 300), const Offset(0, 5000));
        await tester.pumpAndSettle();

        final Finder page603 = find.byKey(
          const ValueKey<String>('quran-page-603'),
        );
        expect(page603, findsOneWidget);
        _expectDisplayedPage(tester, surahName: 'الكافرون', page: 603);
        _expectReaderSurahHeader(tester, data, 109, page: 603);
        _expectSurahHeaders(tester, data, 603);
        _expectFooterPage(tester, 603);
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text('الناس'),
          ),
          findsNothing,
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
        final Finder page604After = find.byKey(
          const ValueKey<String>('quran-page-604'),
        );
        if (page604After.evaluate().isNotEmpty) {
          expect(
            tester.widget<QuranPageSheet>(page604After).surahOverride,
            isNull,
          );
        }
        expect(tester.takeException(), isNull);

        // العودة إلى الصفحة 604 لا تعيد اسم «الناس» القديم، بل تعرض سورة
        // بداية الصفحة «الإخلاص» من الخريطة.
        await tester.dragFrom(const Offset(20, 300), const Offset(0, -5000));
        await tester.pumpAndSettle();

        _expectDisplayedPage(tester, surahName: 'الإخلاص', page: 604);
        _expectReaderSurahHeader(tester, data, 112, page: 604);
        _expectSurahHeaders(tester, data, 604);
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text('الناس'),
          ),
          findsNothing,
        );
        final Finder page604Again = find.byKey(
          const ValueKey<String>('quran-page-604'),
        );
        expect(page604Again, findsOneWidget);
        expect(tester.widget<QuranPageSheet>(page604Again).surahOverride, isNull);
        for (final QuranPageSection section in data.pageContent(604).sections) {
          for (final QuranAyah ayah in section.ayahs) {
            expect(
              _ayahNumberKey(ayah.surahNumber, ayah.ayahNumber),
              findsOneWidget,
            );
          }
        }
        expect(tester.takeException(), isNull);

        await _disposeTree(tester);
      },
    );

    testWidgets(
      'header, footer, juz and surah metadata stay consistent with the displayed page',
      (WidgetTester tester) async {
        final QuranRepository repository = QuranRepository(
          bundle: _FileAssetBundle(),
        );
        await _pumpReader(tester, repository: repository);
        await _settleAsync(tester);
        await _selectSurahFromIndex(tester, 'الفاتحة');

        const List<int> pages = <int>[
          1,
          2,
          50,
          62,
          77,
          106,
          187,
          585,
          587,
          588,
          603,
          604,
        ];
        for (final int page in pages) {
          await _openPageFromIndexSheet(tester, page);
          final QuranPageContent content = data.pageContent(page);
          final int surahNumber = data.ayahMap
              .locate(data.ayahMap.startOfPage(page))
              .surahNumber;
          final String expectedSurah = data.index
              .surahByNumber(surahNumber)
              .nameAr;
          _expectDisplayedPage(
            tester,
            surahName: expectedSurah,
            page: page,
          );
          _expectSurahHeaders(tester, data, page);
          if (content.sections.first.startsSurah) {
            _expectReaderSurahHeader(
              tester,
              data,
              surahNumber,
              page: page,
            );
          }
          expect(
            find.textContaining('–'),
            findsNothing,
            reason: 'headers should use the single surah-start juz for page $page',
          );
          final Finder pageFinder = find.byKey(
            ValueKey<String>('quran-page-$page'),
          );
          final bool pageStartsWithSurah = content.sections.first.startsSurah;
          expect(
            find.descendant(
              of: pageFinder,
              matching: find.text('سورة $expectedSurah'),
            ),
            // سورة تبدأ الصفحة: الهيدر العلوي + مستطيلها. سورة مستمرة:
            // الهيدر العلوي بس.
            pageStartsWithSurah ? findsNWidgets(2) : findsOneWidget,
            reason: 'surah name count on page $page',
          );
          expect(tester.takeException(), isNull);

          final List<QuranPageSection> startedSections =
              <QuranPageSection>[
                for (final QuranPageSection section in content.sections)
                  if (section.startsSurah) section,
              ];
          final int expectedBasmalaSurahs = startedSections
              .where((QuranPageSection section) => section.surahNumber != 9)
              .length;
          expect(
            _keyPrefix('quran-basmala-text-').evaluate().length,
            expectedBasmalaSurahs,
            reason: 'basmala count for page $page',
          );
          for (final QuranPageSection section in startedSections) {
            if (section.surahNumber == 9) {
              expect(
                find.byKey(const ValueKey<String>('quran-basmala-text-9')),
                findsNothing,
              );
            } else if (section.surahNumber == 1) {
              expect(
                find.byKey(
                  const ValueKey<String>('quran-basmala-text-1-1'),
                ),
                findsOneWidget,
              );
            } else {
              expect(
                find.byKey(
                  ValueKey<String>(
                    'quran-basmala-text-${section.surahNumber}',
                  ),
                ),
                findsOneWidget,
              );
            }
          }
          for (final QuranAyah ayah in content.ayahs) {
            expect(
              _ayahNumberKey(ayah.surahNumber, ayah.ayahNumber),
              findsOneWidget,
              reason: 'ayah ${ayah.surahNumber}:${ayah.ayahNumber} on page $page',
            );
          }
        }

        await _disposeTree(tester);
      },
    );

    testWidgets(
      'green app bar and in-page double surah headers stay consistent on 360dp width',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final QuranRepository repository = QuranRepository(
          bundle: _FileAssetBundle(),
        );
        await _pumpReader(tester, repository: repository);
        await _settleAsync(tester);
        await _selectSurahFromIndex(tester, 'الفاتحة');

        expect(tester.takeException(), isNull);
        _expectReaderSurahHeader(tester, data, 1, page: 1);
        final Finder background = find.descendant(
          of: find.byType(AppBar),
          matching: find.byKey(
            const ValueKey<String>('quran-header-background'),
          ),
        );
        expect(background, findsOneWidget);
        final Container backgroundContainer = tester.widget<Container>(
          background,
        );
        final BoxDecoration decoration =
            backgroundContainer.decoration! as BoxDecoration;
        final LinearGradient gradient =
            decoration.gradient! as LinearGradient;
        expect(
          gradient.colors,
          <Color>[AppColors.deepGreen, AppColors.emerald],
        );
        // لا يوجد هيدر ثابت أسفل شريط التطبيق الأخضر.
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.byType(PreferredSize),
          ),
          findsNothing,
        );
        final Finder sheet = find.byKey(const ValueKey<String>('quran-page-1'));
        final Rect sheetRect = tester.getRect(sheet);
        final Finder inlineHeader = find.byKey(
          const ValueKey<String>('quran-surah-header-1'),
        );
        final Finder metaHeader = find.byKey(
          const ValueKey<String>('quran-surah-meta-1'),
        );
        expect(find.descendant(of: sheet, matching: inlineHeader), findsOneWidget);
        expect(find.descendant(of: sheet, matching: metaHeader), findsOneWidget);
        final Rect inlineRect = tester.getRect(inlineHeader);
        final Rect metaRect = tester.getRect(metaHeader);
        expect(metaRect.top, greaterThanOrEqualTo(inlineRect.bottom - 0.5));
        expect(inlineRect.left, greaterThanOrEqualTo(sheetRect.left - 0.5));
        expect(inlineRect.right, lessThanOrEqualTo(sheetRect.right + 0.5));
        expect(metaRect.left, greaterThanOrEqualTo(sheetRect.left - 0.5));
        expect(metaRect.right, lessThanOrEqualTo(sheetRect.right + 0.5));

        // الهيدر العلوي (RTL): الجزء يمينًا، اسم السورة وسطًا، الحزب شمالًا.
        final Rect juzRect = tester.getRect(
          find.byKey(const ValueKey<String>('quran-surah-juz-1')),
        );
        final Rect nameRect = tester.getRect(
          find.byKey(const ValueKey<String>('quran-surah-name-1')),
        );
        final Rect hizbRect = tester.getRect(
          find.byKey(const ValueKey<String>('quran-surah-hizb-1')),
        );
        expect(juzRect.center.dx, greaterThan(nameRect.center.dx));
        expect(nameRect.center.dx, greaterThan(hizbRect.center.dx));
        expect(_headerText(tester, 'quran-surah-juz-1'), 'الجزء ١');
        expect(_headerText(tester, 'quran-surah-name-1'), 'سورة الفاتحة');
        expect(_headerText(tester, 'quran-surah-hizb-1'), 'الحزب ١');

        // المستطيل الأخضر: النوع يمينًا، الاسم بين الرمزين وسطًا، الآيات شمالًا.
        final Rect typeRect = tester.getRect(
          find.byKey(const ValueKey<String>('quran-surah-type-1')),
        );
        final Rect metaNameRect = tester.getRect(
          find.byKey(const ValueKey<String>('quran-surah-meta-name-1')),
        );
        final Rect ayahRect = tester.getRect(
          find.byKey(const ValueKey<String>('quran-surah-ayah-count-1')),
        );
        expect(typeRect.center.dx, greaterThan(metaNameRect.center.dx));
        expect(metaNameRect.center.dx, greaterThan(ayahRect.center.dx));
        expect(_headerText(tester, 'quran-surah-type-1'), 'مكية');
        expect(_headerText(tester, 'quran-surah-meta-name-1'), 'سورة الفاتحة');
        expect(_headerText(tester, 'quran-surah-ayah-count-1'), 'آياتها ٧');
        expect(
          find.descendant(of: metaHeader, matching: find.text('۞')),
          findsNWidgets(2),
        );

        // الصفحة 106 تبدأ بآيات مستمرة من النساء ثم تبدأ فيها سورة المائدة؛
        // الهيدران يظهران لبداية المائدة فقط وبقيم بداية السورة نفسها.
        await _openPageFromIndexSheet(tester, 106);
        _expectSurahHeaders(tester, data, 106);
        expect(find.byKey(const ValueKey<String>('quran-surah-header-4')), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('quran-surah-meta-5')), findsOneWidget);
        expect(_headerText(tester, 'quran-surah-juz-4'), 'الجزء ٦');
        expect(_headerText(tester, 'quran-surah-hizb-4'), 'الحزب ١١');
        expect(_headerText(tester, 'quran-surah-type-5'), 'مدنية');
        expect(_headerText(tester, 'quran-surah-ayah-count-5'), 'آياتها ١٢٠');
        expect(tester.takeException(), isNull);

        await _disposeTree(tester);
      },
    );

    testWidgets(
      'default reader on 360dp uses full 24sp text across content width without side gaps',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final AppState state = await _loadedState(<String, Object>{});
        addTearDown(state.dispose);
        expect(state.fontSize, 24);
        final QuranRepository repository = QuranRepository(
          bundle: _FileAssetBundle(),
        );
        await _pumpReader(
          tester,
          repository: repository,
          state: state,
        );
        await _settleAsync(tester);
        await _selectSurahFromIndex(tester, 'البقرة');
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(state.fontSize, 24);
        expect(find.byKey(const ValueKey<String>('quran-page-2')), findsOneWidget);
        _expectReaderSurahHeader(tester, data, 2, page: 2);
        expect(_renderedAyahFontSize(tester), closeTo(24, 0.001));

        final Finder pageSheet = find.byType(QuranPageSheet).first;
        final Iterable<Text> richTexts = tester.widgetList<Text>(
          find.descendant(
            of: pageSheet,
            matching: find.byWidgetPredicate(
              (Widget widget) => widget is Text && widget.textSpan != null,
            ),
          ),
        );
        expect(richTexts, isNotEmpty);
        for (final Text text in richTexts) {
          expect(text.style?.fontSize, closeTo(24, 0.001));
        }

        final double expectedPageWidth = math.min(360 - 16, 560.0);
        final Size sheetSize = tester.getSize(pageSheet);
        expect(sheetSize.width, closeTo(expectedPageWidth, 0.5));
        final Finder content = find.byKey(
          const ValueKey<String>('quran-page-content-2'),
        );
        final Size contentSize = tester.getSize(content);
        expect(
          contentSize.width,
          closeTo(quranPageContentWidthFor(expectedPageWidth), 0.5),
        );
        final Rect sheetRect = tester.getRect(pageSheet);
        final Rect contentRect = tester.getRect(content);
        expect(
          contentRect.left - sheetRect.left,
          closeTo(sheetRect.right - contentRect.right, 0.6),
        );
        expect(
          contentRect.left - sheetRect.left,
          lessThan(20),
          reason: 'page content must fill the width without side gaps',
        );

        final QuranVerticalPageLayout layout = _verticalLayout(tester);
        expect(layout.viewportWidth, closeTo(360, 0.5));
        expect(layout.pageWidth, closeTo(expectedPageWidth, 0.5));
        final BuildContext contentContext = tester.element(content);
        final double naturalPaperHeight = measureQuranPagePaperHeight(
          data: data,
          page: 2,
          pageWidth: expectedPageWidth,
          fontSize: 24,
          baseStyle: DefaultTextStyle.of(contentContext).style,
          textScaler: MediaQuery.textScalerOf(contentContext),
          locale: Localizations.maybeLocaleOf(contentContext),
          textHeightBehavior:
              DefaultTextStyle.of(contentContext).textHeightBehavior ??
              DefaultTextHeightBehavior.maybeOf(contentContext),
        );
        if (naturalPaperHeight > layout.viewportHeight - 12 + 0.01) {
          expect(layout.isLongPage(2), isTrue);
          expect(
            find.descendant(of: pageSheet, matching: find.byType(Scrollable)),
            findsNothing,
          );
          expect(
            tester.getSize(pageSheet).height,
            greaterThan(layout.viewportHeight - 12.5),
          );
        } else {
          expect(layout.isLongPage(2), isFalse);
        }
        expect(tester.takeException(), isNull);

        await _disposeTree(tester);
      },
    );

    testWidgets(
      'font size slider from reading options changes rendered text and page layout proportionally',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final AppState state = await _loadedState(<String, Object>{});
        addTearDown(state.dispose);
        final QuranRepository repository = QuranRepository(
          bundle: _FileAssetBundle(),
        );
        await _pumpReader(
          tester,
          repository: repository,
          state: state,
        );
        await _settleAsync(tester);
        await _selectSurahFromIndex(tester, 'الفاتحة');
        await _openPageFromIndexSheet(tester, 585);
        _expectFooterPage(tester, 585);

        final QuranVerticalPageLayout layoutBefore = _verticalLayout(tester);
        expect(layoutBefore.isLongPage(585), isTrue);
        final double heightBefore = layoutBefore.itemHeight(585);
        expect(_renderedAyahFontSize(tester), closeTo(24, 0.001));

        // منزلق الخط في ورقة TT لوحده، مش في أدوات المصحف.
        Future<void> openOptions() async {
          await tester.tap(find.byTooltip('حجم الخط'));
          await tester.pumpAndSettle();
          expect(find.textContaining('حجم الخط:'), findsOneWidget);
          expect(find.byType(Slider), findsOneWidget);
        }

        Future<void> closeOptions() async {
          await tester.tap(find.byTooltip('إغلاق'));
          await tester.pumpAndSettle();
          expect(find.byType(Slider), findsNothing);
        }

        await openOptions();
        Rect sliderRect = tester.getRect(find.byType(Slider));
        expect(
          tester.widget<Slider>(find.byType(Slider)).value,
          closeTo(24, 0.001),
        );
        await tester.dragFrom(
          sliderRect.center,
          Offset(sliderRect.width * 0.45, 0),
        );
        await tester.pumpAndSettle();
        final int firstSize = state.fontSize;
        expect(firstSize, isNot(24));
        expect(firstSize, anyOf(18, 36));
        await closeOptions();
        _expectFooterPage(tester, 585);
        expect(_renderedAyahFontSize(tester), closeTo(firstSize.toDouble(), 0.001));
        final double heightAfterFirst = _verticalLayout(tester).itemHeight(585);
        if (firstSize > 24) {
          expect(heightAfterFirst, greaterThan(heightBefore));
        } else {
          expect(heightAfterFirst, lessThan(heightBefore));
        }

        await openOptions();
        sliderRect = tester.getRect(find.byType(Slider));
        expect(
          tester.widget<Slider>(find.byType(Slider)).value,
          closeTo(firstSize.toDouble(), 0.001),
        );
        await tester.dragFrom(
          sliderRect.center,
          Offset(-sliderRect.width * 0.45, 0),
        );
        await tester.pumpAndSettle();
        final int secondSize = state.fontSize;
        expect(secondSize, isNot(firstSize));
        expect(secondSize, anyOf(18, 36));
        await closeOptions();
        _expectFooterPage(tester, 585);
        expect(_renderedAyahFontSize(tester), closeTo(secondSize.toDouble(), 0.001));
        final double heightAfterSecond = _verticalLayout(tester).itemHeight(585);
        if (secondSize > firstSize) {
          expect(heightAfterSecond, greaterThan(heightAfterFirst));
        } else {
          expect(heightAfterSecond, lessThan(heightAfterFirst));
        }
        expect(tester.takeException(), isNull);

        await _disposeTree(tester);
      },
    );

    testWidgets(
      'page 585 renders completely at full size in vertical reading and scrolls inside one expanded page',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final QuranRepository repository = QuranRepository(
          bundle: _FileAssetBundle(),
        );
        await _pumpReader(tester, repository: repository);
        await _settleAsync(tester);
        await _selectSurahFromIndex(tester, 'الفاتحة');
        await _openPageFromIndexSheet(tester, 585);
        expect(tester.takeException(), isNull);

        final QuranVerticalPageLayout layout = _verticalLayout(tester);
        expect(layout.isLongPage(585), isTrue);
        final ScrollController controller = _verticalController(tester);
        expect(controller.offset, closeTo(layout.startOfPage(585), 0.5));
        expect(_renderedAyahFontSize(tester), closeTo(24, 0.001));
        _expectFooterPage(tester, 585);

        final Finder pageSheet = find.byType(QuranPageSheet).first;
        expect(
          find.descendant(of: pageSheet, matching: find.byType(Scrollable)),
          findsNothing,
          reason: 'the long page expands in the vertical list instead of shrinking in an inner viewport',
        );
        final double pagePaperHeight = tester.getSize(pageSheet).height;
        expect(
          pagePaperHeight,
          greaterThan(layout.viewportHeight - 12.5),
          reason: 'page 585 must be taller than the viewport at 24sp',
        );
        final Rect sheetRect = tester.getRect(pageSheet);
        final QuranPageContent content = data.pageContent(585);
        for (final QuranAyah ayah in content.ayahs) {
          final Finder badge = _ayahNumberKey(ayah.surahNumber, ayah.ayahNumber);
          expect(badge, findsOneWidget);
          final Rect badgeRect = tester.getRect(badge);
          expect(badgeRect.left, greaterThanOrEqualTo(sheetRect.left - 0.5));
          expect(badgeRect.right, lessThanOrEqualTo(sheetRect.right + 0.5));
          expect(badgeRect.top, greaterThanOrEqualTo(sheetRect.top - 0.5));
          expect(badgeRect.bottom, lessThanOrEqualTo(sheetRect.bottom + 0.5));
        }
        final Finder footer = find.byKey(
          const ValueKey<String>('quran-page-number-585'),
        );
        expect(footer, findsOneWidget);
        final Rect footerInPageRect = tester.getRect(footer);
        expect(footerInPageRect.top, greaterThanOrEqualTo(sheetRect.top - 0.5));
        expect(
          footerInPageRect.bottom,
          lessThanOrEqualTo(sheetRect.bottom + 0.5),
        );

        final double startOffset = controller.offset;
        await tester.drag(_verticalList(), const Offset(0, -180));
        await tester.pumpAndSettle();
        expect(controller.offset, greaterThan(startOffset + 100));
        expect(controller.offset, lessThan(layout.endOfPage(585)));
        _expectFooterPage(tester, 585);

        await tester.ensureVisible(footer);
        await tester.pumpAndSettle();
        final Rect footerRect = tester.getRect(footer);
        final Rect bodyRect = tester.getRect(_verticalList());
        expect(footerRect.top, greaterThanOrEqualTo(bodyRect.top - 0.5));
        expect(footerRect.bottom, lessThanOrEqualTo(bodyRect.bottom + 0.5));
        _expectFooterPage(tester, 585);

        // التمرير التلقائي بسرعة 1 يمشي بسلاسة داخل الصفحة الطويلة ويبقى فيها.
        controller.jumpTo(layout.startOfPage(585));
        await tester.pumpAndSettle();
        _expectFooterPage(tester, 585);
        await tester.tap(find.byTooltip('التمرير التلقائي'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        final double autoOffset = controller.offset;
        expect(autoOffset, greaterThan(layout.startOfPage(585) + 30));
        expect(autoOffset, lessThan(layout.startOfPage(586)));
        _expectFooterPage(tester, 585);
        await tester.tap(find.byIcon(Icons.pause_rounded));
        await tester.pump();
        await tester.pumpAndSettle();
        // داخل الصفحة الطويلة يبقى موضع التوقف على حاله دون قفز لبداية الصفحة.
        expect(controller.offset, closeTo(autoOffset, 0.5));
        _expectFooterPage(tester, 585);
        expect(tester.takeException(), isNull);

        await _disposeTree(tester);
      },
    );

    testWidgets(
      'vertical swipe moves at most one page and snaps short pages to full pages',
      (WidgetTester tester) async {
        final QuranRepository repository = QuranRepository(
          bundle: _FileAssetBundle(),
        );
        await _pumpReader(tester, repository: repository);
        await _settleAsync(tester);
        await _selectSurahFromIndex(tester, 'الفاتحة');

        final ScrollController controller = _verticalController(tester);
        final QuranVerticalPageLayout layout = _verticalLayout(tester);
        expect(controller.offset, 0);
        final double page2Start = layout.startOfPage(2);

        // الصفحة الأولى أطول من الشاشة بالحجم الافتراضي، فالسحبة الخفيفة
        // بتتحرك جواها بحرية وتستقر مكان ما وقفت من غير قفز لبدايتها.
        expect(layout.isLongPage(1), isTrue);
        await tester.drag(_verticalList(), const Offset(0, -30));
        await tester.pumpAndSettle();
        _expectDisplayedPage(tester, surahName: 'الفاتحة', page: 1);
        expect(controller.offset, closeTo(30, 0.5));

        // سحبة ثقيلة للأمام لا تتجاوز بداية الصفحة التالية.
        await tester.drag(_verticalList(), const Offset(0, -5000));
        await tester.pumpAndSettle();
        _expectDisplayedPage(tester, surahName: 'البقرة', page: 2);
        expect(controller.offset, closeTo(page2Start, 0.5));

        // الانتقال إلى الصفحة 3 ثم سحبة ثقيلة للخلف لا ترجع أكثر من صفحة.
        await _openPageFromIndexSheet(tester, 3);
        final QuranVerticalPageLayout layoutAfter = _verticalLayout(tester);
        expect(controller.offset, closeTo(layoutAfter.startOfPage(3), 0.5));
        await tester.drag(_verticalList(), const Offset(0, 5000));
        await tester.pumpAndSettle();
        _expectDisplayedPage(
          tester,
          surahName: _surahNameForPage(data, 2),
          page: 2,
        );
        expect(controller.offset, closeTo(layoutAfter.startOfPage(2), 0.5));

        // وسحبة ثقيلة للأمام من الصفحة 2 لا تتجاوز بداية الصفحة 3.
        await tester.drag(_verticalList(), const Offset(0, -5000));
        await tester.pumpAndSettle();
        _expectDisplayedPage(
          tester,
          surahName: _surahNameForPage(data, 3),
          page: 3,
        );
        expect(controller.offset, closeTo(layoutAfter.startOfPage(3), 0.5));
        expect(find.byType(Scrollable), findsNWidgets(1));
        expect(tester.takeException(), isNull);

        await _disposeTree(tester);
      },
    );

    testWidgets(
      'horizontal mode swipes forward and back with synchronized header and page content',
      (WidgetTester tester) async {
        final AppState state = await _loadedState(<String, Object>{
          'reading_mode': 'horizontal',
        });
        addTearDown(state.dispose);
        final QuranRepository repository = QuranRepository(
          bundle: _FileAssetBundle(),
        );
        await _pumpReader(
          tester,
          repository: repository,
          state: state,
        );
        await _settleAsync(tester);
        await _selectSurahFromIndex(tester, 'الفاتحة');

        expect(_horizontalPageView(), findsOneWidget);
        _expectDisplayedPage(tester, surahName: 'الفاتحة', page: 1);
        final PageController controller = _horizontalController(tester);
        expect(controller.page, closeTo(0, 0.01));

        // سحبة خفيفة أقل من العتبة لا تغادر الصفحة الأولى.
        await tester.drag(_horizontalPageView(), const Offset(30, 0));
        await tester.pumpAndSettle();
        _expectDisplayedPage(tester, surahName: 'الفاتحة', page: 1);
        expect(controller.page, closeTo(0, 0.01));

        // في اتجاه القراءة العربي (RTL) السحب نحو اليمين يتقدم للصفحة التالية.
        await tester.fling(
          _horizontalPageView(),
          const Offset(500, 0),
          1200,
        );
        await tester.pumpAndSettle();
        _expectDisplayedPage(tester, surahName: 'البقرة', page: 2);
        expect(controller.page, closeTo(1, 0.01));

        // سحبة قوية جدًا لا تتجاوز الصفحة التالية مباشرة.
        await tester.drag(_horizontalPageView(), const Offset(1600, 0));
        await tester.pumpAndSettle();
        _expectFooterPage(tester, 3);
        expect(controller.page, closeTo(2, 0.01));

        // والسحب المعاكس القوي لا يتجاوز الصفحة السابقة مباشرة.
        await tester.drag(_horizontalPageView(), const Offset(-1600, 0));
        await tester.pumpAndSettle();
        _expectDisplayedPage(tester, surahName: 'البقرة', page: 2);
        expect(controller.page, closeTo(1, 0.01));

        await tester.fling(
          _horizontalPageView(),
          const Offset(-500, 0),
          1200,
        );
        await tester.pumpAndSettle();
        _expectDisplayedPage(tester, surahName: 'الفاتحة', page: 1);
        expect(controller.page, closeTo(0, 0.01));
        expect(tester.takeException(), isNull);

        await _disposeTree(tester);
      },
    );

    testWidgets(
      'vertical auto-scroll moves actual content across pages, defaults to speed 1, stops, resumes and ends at page 604',
      (WidgetTester tester) async {
        final AppState state = await _loadedState(<String, Object>{
          'vertical_speed': 9,
        });
        addTearDown(state.dispose);
        expect(state.verticalSpeed, 9);
        final QuranRepository repository = QuranRepository(
          bundle: _FileAssetBundle(),
        );
        await _pumpReader(
          tester,
          repository: repository,
          state: state,
        );
        await _settleAsync(tester);
        await _selectSurahFromIndex(tester, 'الفاتحة');

        final ScrollController controller = _verticalController(tester);
        expect(controller.offset, 0);

        await tester.tap(find.byTooltip('التمرير التلقائي'));
        await tester.pump();
        expect(state.verticalSpeed, 1);
        expect(_autoSpeedLabel('١'), findsOneWidget);
        expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

        await tester.pump(const Duration(seconds: 1));
        expect(controller.offset, greaterThan(10));
        final QuranVerticalPageLayout layout = _verticalLayout(tester);
        final double page2Start = layout.startOfPage(2);
        // نتقدّم بالتمرير التلقائي حتى ندخل الصفحة الثانية ثم نوقفه.
        int guard = 0;
        while (controller.offset < page2Start + 5 && guard < 400) {
          await tester.pump(const Duration(milliseconds: 100));
          guard++;
        }
        expect(controller.offset, greaterThanOrEqualTo(page2Start + 5));
        _expectDisplayedPage(
          tester,
          surahName: _surahNameForPage(data, 2),
          page: 2,
        );

        final double preStop = controller.offset;
        await tester.tap(find.byIcon(Icons.pause_rounded));
        await tester.pump();
        expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
        await tester.pumpAndSettle();
        // التوقف اليدوي يثبّت الصفحة القصيرة على حد صفحة كاملة، ويُبقي الموضع
        // داخل الصفحة الطويلة كما هو دون قفز.
        final double settled = layout.settleOffsetFor(
          preStop,
          controller.position.maxScrollExtent,
        );
        expect(controller.offset, closeTo(settled, 0.5));
        _expectDisplayedPage(
          tester,
          surahName: _surahNameForPage(data, 2),
          page: 2,
        );
        await tester.pump(const Duration(seconds: 2));
        expect(controller.offset, closeTo(settled, 0.5));

        await tester.tap(find.byIcon(Icons.play_arrow_rounded));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(controller.offset, greaterThan(settled + 1));

        await tester.tap(find.byIcon(Icons.add_circle_outline_rounded));
        await tester.pump();
        expect(state.verticalSpeed, 2);
        expect(_autoSpeedLabel('٢'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.remove_circle_outline_rounded));
        await tester.pump();
        expect(state.verticalSpeed, 1);
        expect(_autoSpeedLabel('١'), findsOneWidget);

        final double beforeSecondStop = controller.offset;
        await tester.tap(find.byIcon(Icons.pause_rounded));
        await tester.pump();
        await tester.pumpAndSettle();
        final double afterStop = controller.offset;
        expect(
          afterStop,
          closeTo(
            layout.settleOffsetFor(
              beforeSecondStop,
              controller.position.maxScrollExtent,
            ),
            0.5,
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        expect(controller.offset, closeTo(afterStop, 0.01));

        await _openPageFromIndexSheet(tester, 604);
        _expectDisplayedPage(tester, surahName: 'الإخلاص', page: 604);
        final double maxOffset = controller.position.maxScrollExtent;
        final double page604Start = layout
            .startOfPage(604)
            .clamp(0.0, maxOffset)
            .toDouble();
        expect(controller.offset, closeTo(page604Start, 0.5));
        await tester.tap(find.byTooltip('التمرير التلقائي'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        if (page604Start < maxOffset - 0.5) {
          // إذا كانت الصفحة الأخيرة أطول من الشاشة يكمل التمرير داخلها ثم
          // يتوقف عند نهايتها.
          await tester.pump(const Duration(seconds: 30));
        }
        expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
        expect(controller.offset, closeTo(maxOffset, 0.01));
        await tester.pump(const Duration(seconds: 1));
        expect(controller.offset, closeTo(maxOffset, 0.01));
        expect(tester.takeException(), isNull);

        await _disposeTree(tester);
      },
    );

    testWidgets(
      'user drag interrupts vertical auto-scroll and snaps to a complete page',
      (WidgetTester tester) async {
        final QuranRepository repository = QuranRepository(
          bundle: _FileAssetBundle(),
        );
        await _pumpReader(tester, repository: repository);
        await _settleAsync(tester);
        await _selectSurahFromIndex(tester, 'الفاتحة');

        final ScrollController controller = _verticalController(tester);
        await tester.tap(find.byTooltip('التمرير التلقائي'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        expect(controller.offset, greaterThan(0));
        expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

        final double beforeDrag = controller.offset;
        await tester.drag(_verticalList(), const Offset(0, -400));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
        expect(find.byIcon(Icons.pause_rounded), findsNothing);
        final QuranVerticalPageLayout layout = _verticalLayout(tester);
        // الصفحة الأولى طويلة، فالسحب بيستقر جوهها مكان ما وقف
        // وما بيقفزش لبداية الصفحة التانية.
        expect(controller.offset, greaterThan(beforeDrag + 300));
        expect(controller.offset, lessThan(layout.startOfPage(2)));
        expect(layout.pageAtOffset(controller.offset), 1);
        final double stoppedOffset = controller.offset;
        await tester.pump(const Duration(seconds: 2));
        expect(controller.offset, closeTo(stoppedOffset, 0.01));
        expect(tester.takeException(), isNull);

        await _disposeTree(tester);
      },
    );

    testWidgets(
      'tapping the reading area stops vertical auto-scroll and settles to a full page',
      (WidgetTester tester) async {
        final QuranRepository repository = QuranRepository(
          bundle: _FileAssetBundle(),
        );
        await _pumpReader(tester, repository: repository);
        await _settleAsync(tester);
        await _selectSurahFromIndex(tester, 'الفاتحة');

        final ScrollController controller = _verticalController(tester);
        final QuranVerticalPageLayout layout = _verticalLayout(tester);
        await tester.tap(find.byTooltip('التمرير التلقائي'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(controller.offset, greaterThan(0));
        expect(controller.offset, lessThan(layout.viewportHeight / 2));
        expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

        final double beforeTap = controller.offset;
        // اللمس بره ورقة الصفحة: اللمس على نص آية بقى بيفتح تفسيرها.
        await tester.tapAt(const Offset(20, 300));
        await tester.pump();
        expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
        expect(find.byIcon(Icons.pause_rounded), findsNothing);
        await tester.pumpAndSettle();
        // الصفحة الأولى طويلة، فالتوقف بيبقى مكان ما وقف القارئ جواها
        // من غير قفز لبدايتها.
        expect(controller.offset, closeTo(beforeTap, 0.5));
        expect(layout.pageAtOffset(controller.offset), 1);
        _expectDisplayedPage(tester, surahName: 'الفاتحة', page: 1);
        await tester.pump(const Duration(seconds: 1));
        expect(controller.offset, closeTo(beforeTap, 0.5));
        expect(tester.takeException(), isNull);

        await _disposeTree(tester);
      },
    );

    testWidgets(
      'horizontal auto-scroll defaults to speed 1, continues across pages, stops and resumes',
      (WidgetTester tester) async {
        final AppState state = await _loadedState(<String, Object>{
          'reading_mode': 'horizontal',
          'horizontal_speed': 7,
        });
        addTearDown(state.dispose);
        expect(state.horizontalSpeed, 7);
        final QuranRepository repository = QuranRepository(
          bundle: _FileAssetBundle(),
        );
        await _pumpReader(
          tester,
          repository: repository,
          state: state,
        );
        await _settleAsync(tester);
        await _selectSurahFromIndex(tester, 'الفاتحة');

        final PageController controller = _horizontalController(tester);
        await tester.tap(find.byTooltip('التمرير التلقائي'));
        await tester.pump();
        expect(state.horizontalSpeed, 1);
        expect(_autoSpeedLabel('١'), findsOneWidget);
        expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

        await tester.pump(const Duration(seconds: 4));
        expect(controller.page, greaterThan(1));
        final double viewport = controller.position.viewportDimension;
        expect(controller.position.pixels, greaterThan(viewport));

        await tester.tap(find.byIcon(Icons.pause_rounded));
        await tester.pump();
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
        final double stoppedPage = controller.page!;
        expect(stoppedPage, closeTo(stoppedPage.roundToDouble(), 0.01));
        expect(stoppedPage, closeTo(1, 0.01));
        _expectDisplayedPage(tester, surahName: 'البقرة', page: 2);
        final double stoppedOffset = controller.position.pixels;
        await tester.pump(const Duration(seconds: 2));
        expect(controller.position.pixels, closeTo(stoppedOffset, 0.01));

        await tester.tap(find.byIcon(Icons.play_arrow_rounded));
        await tester.pump();
        await tester.pump(const Duration(seconds: 4));
        expect(controller.page, greaterThan(2));

        await tester.tap(find.byIcon(Icons.pause_rounded));
        await tester.pump();
        await tester.pumpAndSettle();
        final double resumedPage = controller.page!;
        expect(resumedPage, closeTo(resumedPage.roundToDouble(), 0.01));
        expect(resumedPage, closeTo(2, 0.01));
        _expectDisplayedPage(tester, surahName: 'البقرة', page: 3);

        await tester.tap(find.byTooltip('إغلاق'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('إغلاق'), findsNothing);
        expect(find.byIcon(Icons.pause_rounded), findsNothing);
        final double closedOffset = controller.position.pixels;
        await tester.pump(const Duration(seconds: 3));
        expect(controller.position.pixels, closeTo(closedOffset, 0.01));
        expect(tester.takeException(), isNull);

        await _disposeTree(tester);
      },
    );

    testWidgets(
      'all 604 pages render without overflow in vertical and horizontal layouts under accessibility text overrides',
      (WidgetTester tester) async {
        const double viewportWidth = 360;
        const double viewportHeight = 560;
        const double fontSize = 24;
        const double textScale = 1.1;
        const bool boldText = true;
        const double lineHeightScaleFactor = 1.08;
        const double letterSpacing = 0.2;
        const double wordSpacing = 0.4;
        late TextStyle baseStyle;
        late TextHeightBehavior? textHeightBehavior;
        final ValueNotifier<({int page, double height})> current =
            ValueNotifier<({int page, double height})>(
              (page: 1, height: viewportHeight - 12),
            );
        addTearDown(current.dispose);

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: AppStrings.supportedLocales,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            builder: (BuildContext context, Widget? child) {
              return MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(
                      textScaler: const TextScaler.linear(textScale),
                      boldText: boldText,
                    )
                    .applyTextStyleOverrides(
                      lineHeightScaleFactorOverride: lineHeightScaleFactor,
                      letterSpacingOverride: letterSpacing,
                      wordSpacingOverride: wordSpacing,
                      paragraphSpacingOverride: null,
                    ),
                child: child!,
              );
            },
            home: Scaffold(
              body: Builder(
                builder: (BuildContext context) {
                  baseStyle = DefaultTextStyle.of(context).style;
                  textHeightBehavior =
                      DefaultTextStyle.of(context).textHeightBehavior ??
                      DefaultTextHeightBehavior.maybeOf(context);
                  return OverflowBox(
                    alignment: Alignment.topCenter,
                    minWidth: 0,
                    maxWidth: double.infinity,
                    minHeight: 0,
                    maxHeight: double.infinity,
                    child: ValueListenableBuilder<
                      ({int page, double height})
                    >(
                      valueListenable: current,
                      builder:
                          (
                            BuildContext context,
                            ({int page, double height}) value,
                            Widget? child,
                          ) {
                            return SizedBox(
                              width: 344,
                              height: value.height,
                              child: QuranPageSheet(
                                data: data,
                                page: value.page,
                                paletteIndex: 0,
                                fontSize: fontSize,
                              ),
                            );
                          },
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pump();

        final QuranVerticalPageLayout layout = quranVerticalPageLayoutFor(
          data: data,
          viewportWidth: viewportWidth,
          viewportHeight: viewportHeight,
          fontSize: fontSize,
          horizontalMargin: 8,
          verticalMargin: 6,
          baseStyle: baseStyle,
          textScaler: const TextScaler.linear(textScale),
          locale: const Locale('ar'),
          textHeightBehavior: textHeightBehavior,
          boldText: boldText,
          lineHeightScaleFactor: lineHeightScaleFactor,
          letterSpacing: letterSpacing,
          wordSpacing: wordSpacing,
        );
        expect(layout.pageWidth, closeTo(344, 0.001));

        for (final bool vertical in <bool>[true, false]) {
          for (int page = 1; page <= data.pageCount; page++) {
            final double height = vertical
                ? math.max(60.0, layout.itemHeight(page) - 12)
                : viewportHeight - 12;
            current.value = (page: page, height: height);
            await tester.pump();
            final String mode = vertical ? 'vertical' : 'horizontal';
            final Object? exception = tester.takeException();
            expect(
              exception,
              isNull,
              reason: '$mode layout overflowed on page $page',
            );
            final Finder sheet = find.byType(QuranPageSheet);
            expect(sheet, findsOneWidget);
            final Finder footer = find.byKey(
              ValueKey<String>('quran-page-number-$page'),
            );
            expect(
              footer,
              findsOneWidget,
              reason: '$mode page $page footer missing',
            );
            final Finder content = find.byKey(
              ValueKey<String>('quran-page-content-$page'),
            );
            final Finder sections = find.byKey(
              ValueKey<String>('quran-page-sections-$page'),
            );
            expect(content, findsOneWidget);
            expect(sections, findsOneWidget);
            expect(
              tester.getSize(sections).height,
              lessThanOrEqualTo(tester.getSize(content).height + 0.6),
              reason: '$mode page $page content was under-measured',
            );
            final Finder innerScrollable = find.descendant(
              of: sheet,
              matching: find.byType(Scrollable),
            );
            if (vertical) {
              expect(
                innerScrollable,
                findsNothing,
                reason: 'vertical page $page must expand without inner scroll',
              );
            } else if (layout.isLongPage(page)) {
              expect(
                innerScrollable,
                findsOneWidget,
                reason: 'horizontal long page $page must scroll internally',
              );
            } else {
              expect(
                innerScrollable,
                findsNothing,
                reason: 'horizontal short page $page must not scroll internally',
              );
            }
          }
        }

        await _disposeTree(tester);
      },
    );

    testWidgets(
      'first open avoids measuring all pages and index selection navigates on the next frame',
      (WidgetTester tester) async {
        final QuranRepository repository = QuranRepository(
          bundle: _FileAssetBundle(),
        );
        final Stopwatch openWatch = Stopwatch()..start();
        await _pumpReader(tester, repository: repository);
        await _settleAsync(tester);
        openWatch.stop();
        expect(find.byType(QuranIndexView), findsOneWidget);

        final Finder search = find.byType(TextField).first;
        await tester.enterText(search, 'الفاتحة');
        await tester.pump();
        final Stopwatch selectWatch = Stopwatch()..start();
        await tester.tap(find.widgetWithText(InkWell, 'الفاتحة'));
        await tester.pump();
        selectWatch.stop();
        expect(find.byType(QuranIndexView), findsNothing);
        _expectDisplayedPage(tester, surahName: 'الفاتحة', page: 1);

        final ListView list = tester.widget<ListView>(_verticalList());
        final SliverChildBuilderDelegate delegate =
            list.childrenDelegate as SliverChildBuilderDelegate;
        final double estimate = delegate.estimateMaxScrollOffset(
          0,
          0,
          0,
          0,
        )!;
        final QuranVerticalPageLayout layout = _verticalLayout(tester);
        final double shortPagesExtent =
            layout.viewportHeight * data.pageCount;
        expect(estimate, greaterThanOrEqualTo(shortPagesExtent - 0.5));
        expect(
          estimate,
          lessThanOrEqualTo(shortPagesExtent + layout.viewportHeight * 4),
          reason: 'first open must not pre-measure all 604 pages',
        );
        expect(
          openWatch.elapsedMilliseconds,
          lessThan(10000),
          reason: 'first reader open took ${openWatch.elapsedMilliseconds} ms',
        );
        expect(
          selectWatch.elapsedMilliseconds,
          lessThan(3000),
          reason:
              'index selection took ${selectWatch.elapsedMilliseconds} ms',
        );
        expect(tester.takeException(), isNull);

        await _disposeTree(tester);
      },
    );
  });
}
