import 'dart:math' as math;

import 'package:flutter/gestures.dart';

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../models/quran_ayah_map.dart';
import '../../models/quran_content_models.dart';
import '../../models/quran_index.dart';
import '../../services/quran_ayah_marks_service.dart';
import '../../services/quran_repository.dart';
import '../../theme/app_colors.dart';

/// يُستدعى عند الضغط على آية في الصفحة لفتح تفسيرها.
typedef QuranAyahTapCallback = void Function(QuranAyah ayah);

/// ألوان ورق المصحف المتاحة في خيارات المظاهر.
class QuranPagePalette {
  const QuranPagePalette({
    required this.nameAr,
    required this.nameEn,
    required this.background,
    required this.ink,
  });

  final String nameAr;
  final String nameEn;
  final Color background;
  final Color ink;

  static const List<QuranPagePalette> all = <QuranPagePalette>[
    QuranPagePalette(
      nameAr: 'كريمي',
      nameEn: 'Cream',
      background: Color(0xFFF1DFBA),
      ink: AppColors.deepGreen,
    ),
    QuranPagePalette(
      nameAr: 'أبيض دافئ',
      nameEn: 'Warm white',
      background: Color(0xFFFFFFFF),
      ink: AppColors.deepGreen,
    ),
    QuranPagePalette(
      nameAr: 'أخضر فاتح',
      nameEn: 'Sage',
      background: Color(0xFFCFE3C2),
      ink: AppColors.deepGreen,
    ),
  ];

  static QuranPagePalette byIndex(int index) {
    if (index < 0 || index >= all.length) {
      return all.first;
    }
    return all[index];
  }
}

/// تسمية نطاق الجزء المشتق من خريطة الآيات.
String quranJuzRangeLabel(AppStrings strings, QuranUnitRange range) {
  final String first = strings.juzLabel(range.first);
  if (range.isSingle) {
    return first;
  }
  return '$first–${range.last}';
}

/// تسمية نطاق الحزب المشتق من خريطة الآيات.
String quranHizbRangeLabel(AppStrings strings, QuranUnitRange range) {
  final String first = strings.hizbLabel(range.first);
  if (range.isSingle) {
    return first;
  }
  return '$first–${range.last}';
}

String quranArabicDigits(int value) {
  const List<String> digits = <String>[
    '٠',
    '١',
    '٢',
    '٣',
    '٤',
    '٥',
    '٦',
    '٧',
    '٨',
    '٩',
  ];
  final StringBuffer buffer = StringBuffer();
  for (final int codeUnit in value.toString().codeUnits) {
    buffer.write(digits[codeUnit - 48]);
  }
  return buffer.toString();
}

/// نتيجة فصل البسملة المعروضة عن أول آية في بداية السورة.
///
/// لا يغيّر هذا الفصل النص المخزّن ولا يضيف بسملة غير موجودة في المصدر؛
/// كل ما يفعله هو اقتطاع البادئة الحرفية من عرض أول آية إن كانت موجودة.
class QuranBasmalaSplit {
  const QuranBasmalaSplit({
    required this.leadingBasmala,
    required this.firstAyahText,
    required this.basmalaIsAyah,
  });

  /// نص البسملة الحرفي كما ورد في أول آية، أو `null` إن لم تبدأ بها الآية.
  final String? leadingBasmala;

  /// النص المتبقي لأول آية بعد البسملة، أو النص الأصلي كاملًا إن لم تُفصل.
  final String firstAyahText;

  /// هل كان نص أول آية هو البسملة وحدها (الفاتحة)؟
  final bool basmalaIsAyah;

  bool get hasBasmala => leadingBasmala != null;

  bool get hasRemainingFirstAyah => firstAyahText.isNotEmpty;
}

/// يفصل بسملة بداية السورة المعروضة دون تعديل أي حرف من النص العثماني.
///
/// البسملة القياسية تؤخذ حرفيًا من نص [canonicalBasmala] (أول آية في الفاتحة).
/// كما تُدعم صيغة سورتي التين والقدر الواردة في مصدر Tanzil بعلامة الشدة على
/// الباء، وتُعرض تلك الصيغة الحرفية نفسها دون تطبيعها إلى الصيغة القياسية.
QuranBasmalaSplit splitQuranOpeningBasmala({
  required bool startsSurah,
  required String firstAyahText,
  required String canonicalBasmala,
}) {
  if (!startsSurah || canonicalBasmala.isEmpty) {
    return QuranBasmalaSplit(
      leadingBasmala: null,
      firstAyahText: firstAyahText,
      basmalaIsAyah: false,
    );
  }

  if (firstAyahText == canonicalBasmala) {
    return QuranBasmalaSplit(
      leadingBasmala: canonicalBasmala,
      firstAyahText: '',
      basmalaIsAyah: true,
    );
  }

  final List<String> candidates = <String>[canonicalBasmala];
  // صيغة «بِّسْمِ ...» في سورتي التين والقدر في مصدر Tanzil المعتمد.
  final String variantBasmala =
      '${canonicalBasmala.substring(0, 1)}\u0651${canonicalBasmala.substring(1)}';
  if (variantBasmala != canonicalBasmala) {
    candidates.add(variantBasmala);
  }

  for (final String candidate in candidates) {
    final String prefix = '$candidate ';
    if (firstAyahText.startsWith(prefix)) {
      return QuranBasmalaSplit(
        leadingBasmala: candidate,
        firstAyahText: firstAyahText.substring(prefix.length),
        basmalaIsAyah: false,
      );
    }
  }

  return QuranBasmalaSplit(
    leadingBasmala: null,
    firstAyahText: firstAyahText,
    basmalaIsAyah: false,
  );
}

// ===== قياس صفحات المصحف =====
//
// لا تُصغَّر الصفحة أبدًا باستخدام FittedBox ولا يُخفَّض حجم الخط المطلوب من
// الإعدادات. يُقاس ارتفاع المحتوى الفعلي بالحجم المطلوب نفسه، ثم تتمدد الصفحة
// الطويلة ويُمرَّر داخلها (أو عبر قائمة القراءة الرأسية) بدل ضغط النص أو قصّه.

const double _sectionVerticalSpacing = 8;
const double _basmalaVerticalSpacing = 6;
const double _ayahLineHeight = 1.65;
const double _basmalaLineHeight = 1.42;
const double _pageHeaderHeight = 40;
const double _pageHeaderGap = 8;
const double _surahMetaHeight = 54;
const double _surahMetaBottomSpacing = 6;
const double _surahHeaderBlockHeight =
    _surahMetaHeight + _surahMetaBottomSpacing;
const double _pageHeaderBlockHeight = _pageHeaderHeight + _pageHeaderGap;
const double _pageContentPaddingHorizontal = 10;
const double _pageContentPaddingTop = 8;
const double _pageContentPaddingBottom = 20;
const double _badgeHorizontalMargin = 2.5;
const double _badgePaddingHorizontal = 5;
const double _badgePaddingVertical = 1;
const double _badgeBorderWidth = 1;
const double _pageOuterBorderWidth = 2.5;
const double _pageOuterPadding = 4;
const double _pageInnerBorderWidth = 1;

/// ارتفاع تذييل رقم الصفحة الثابت حتى تتطابق أبعاد الورقة المحسوبة مع المعروضة.
const double quranPageFooterHeight = 44;

/// مجموع الحواف والإطار والحشوة الأفقية لورقة المصحف.
const double quranPageHorizontalChrome =
    2 *
    (_pageOuterBorderWidth +
        _pageOuterPadding +
        _pageInnerBorderWidth +
        _pageContentPaddingHorizontal);

/// مجموع الحواف والإطار وحشوة المحتوى الرأسية وتذييل الصفحة.
const double quranPageVerticalChrome =
    2 * (_pageOuterBorderWidth + _pageOuterPadding + _pageInnerBorderWidth) +
    _pageContentPaddingTop +
    _pageContentPaddingBottom +
    quranPageFooterHeight;

/// هامش أمان لارتفاع الصفحات الطويلة حتى لا يحدث تجاوز كسري في التخطيط
/// عند اختلاف مقاييس الخط أو التقريب بين القياس والرسم على الأجهزة.
const double quranPageLongHeightSafety = 32;

/// عرض المحتوى النصي المتاح داخل ورقة بعرض [pageWidth].
double quranPageContentWidthFor(double pageWidth) {
  return math.max(0, pageWidth - quranPageHorizontalChrome);
}

double _badgeFontSize(double fontSize) {
  return (fontSize * 0.42).clamp(9.5, 14.0).toDouble();
}

Size _ayahBadgeSize({
  required int number,
  required double fontSize,
  required TextScaler textScaler,
}) {
  final double scaledFontSize = textScaler.scale(_badgeFontSize(fontSize));
  final int digits = number.toString().length;
  // عرض تقديري ثابت لكل رقم مع توسيط النص داخل مساحة صريحة الأبعاد، وبذلك
  // يتطابق حجم العنصر الفعلي مع أبعاد الـPlaceholder المستخدمة في القياس.
  final double digitWidth = scaledFontSize * 0.62;
  return Size(
    digits * digitWidth +
        (_badgePaddingHorizontal + _badgeBorderWidth) * 2 +
        _badgeHorizontalMargin * 2,
    scaledFontSize * 1.2 +
        (_badgePaddingVertical + _badgeBorderWidth) * 2,
  );
}

class _RenderedAyah {
  const _RenderedAyah({required this.ayah, required this.text});

  final QuranAyah ayah;
  final String text;
}

class _QuranSectionPlan {
  const _QuranSectionPlan({
    required this.section,
    required this.split,
    required this.displayedAyahs,
    required this.surah,
    required this.juz,
    required this.hizb,
  });

  final QuranPageSection section;
  final QuranBasmalaSplit split;
  final List<_RenderedAyah> displayedAyahs;

  /// بيانات السورة عند بداية السورة فقط؛ تبقى `null` في الأقسام المستمرة.
  final SurahInfo? surah;
  final int? juz;
  final int? hizb;
}

class _QuranPagePlan {
  const _QuranPagePlan({
    required this.content,
    required this.sections,
    required this.headerSurah,
    required this.headerJuz,
    required this.headerHizb,
  });

  final QuranPageContent content;
  final List<_QuranSectionPlan> sections;
  final SurahInfo headerSurah;
  final int headerJuz;
  final int headerHizb;
}

class _QuranPageDataCache {
  _QuranPageDataCache(this.data)
    : canonicalBasmala = data.text.ayahText(1),
      _plans = List<_QuranPagePlan?>.filled(data.pageCount, null);

  final QuranData data;
  final String canonicalBasmala;
  final List<_QuranPagePlan?> _plans;

  /// يُبنى تخطيط الصفحة عند أول حاجة إليها فقط؛ لا تُحلَّل كل الصفحات الـ604
  /// دفعة واحدة عند فتح الوضع الرأسي أو النقر على سورة من الفهرس.
  _QuranPagePlan planOf(int page) {
    final int safePage = page.clamp(1, data.pageCount);
    return _plans[safePage - 1] ??= _buildPlan(safePage);
  }

  _QuranPagePlan _buildPlan(int page) {
    final QuranPageContent content = data.pageContent(page);
    final List<_QuranSectionPlan> sections = <_QuranSectionPlan>[];
    for (int index = 0; index < content.sections.length; index++) {
      final QuranPageSection section = content.sections[index];
      final QuranAyah firstAyah = section.ayahs.first;
      final QuranBasmalaSplit split = splitQuranOpeningBasmala(
        startsSurah: section.startsSurah,
        firstAyahText: firstAyah.text,
        canonicalBasmala: canonicalBasmala,
      );
      final List<_RenderedAyah> displayedAyahs = <_RenderedAyah>[];
      for (int i = 0; i < section.ayahs.length; i++) {
        final QuranAyah ayah = section.ayahs[i];
        if (i == 0) {
          if (split.hasRemainingFirstAyah) {
            displayedAyahs.add(
              _RenderedAyah(ayah: ayah, text: split.firstAyahText),
            );
          }
        } else {
          displayedAyahs.add(_RenderedAyah(ayah: ayah, text: ayah.text));
        }
      }

      SurahInfo? surah;
      int? juz;
      int? hizb;
      if (section.startsSurah) {
        surah = data.index.surahByNumber(section.surahNumber);
        final AyahLocation start = data.ayahMap.locate(
          data.ayahMap.startOfSurah(section.surahNumber),
        );
        juz = start.juz;
        hizb = start.hizb;
      }

      sections.add(
        _QuranSectionPlan(
          section: section,
          split: split,
          displayedAyahs: displayedAyahs,
          surah: surah,
          juz: juz,
          hizb: hizb,
        ),
      );
    }
    final AyahLocation pageStart = data.ayahMap.locate(
      data.ayahMap.startOfPage(page),
    );
    return _QuranPagePlan(
      content: content,
      sections: sections,
      headerSurah: data.index.surahByNumber(pageStart.surahNumber),
      headerJuz: pageStart.juz,
      headerHizb: pageStart.hizb,
    );
  }
}

final Expando<_QuranPageDataCache> _quranPageDataCaches =
    Expando<_QuranPageDataCache>('quran-page-data-cache');

_QuranPageDataCache _pageDataCache(QuranData data) {
  return _quranPageDataCaches[data] ??= _QuranPageDataCache(data);
}

class _QuranMeasureKey {
  const _QuranMeasureKey({
    required this.page,
    required this.width,
    required this.fontSize,
    required this.baseStyle,
    required this.textScaler,
    required this.locale,
    required this.textHeightBehavior,
    required this.boldText,
    required this.lineHeightScaleFactor,
    required this.letterSpacing,
    required this.wordSpacing,
  });

  final int page;
  final double width;
  final double fontSize;
  final TextStyle baseStyle;
  final TextScaler textScaler;
  final Locale? locale;
  final TextHeightBehavior? textHeightBehavior;
  final bool boldText;
  final double? lineHeightScaleFactor;
  final double? letterSpacing;
  final double? wordSpacing;

  @override
  bool operator ==(Object other) {
    return other is _QuranMeasureKey &&
        other.page == page &&
        other.width == width &&
        other.fontSize == fontSize &&
        other.baseStyle == baseStyle &&
        other.textScaler == textScaler &&
        other.locale == locale &&
        other.textHeightBehavior == textHeightBehavior &&
        other.boldText == boldText &&
        other.lineHeightScaleFactor == lineHeightScaleFactor &&
        other.letterSpacing == letterSpacing &&
        other.wordSpacing == wordSpacing;
  }

  @override
  int get hashCode {
    return Object.hash(
      page,
      width,
      fontSize,
      baseStyle,
      textScaler,
      locale,
      textHeightBehavior,
      boldText,
      lineHeightScaleFactor,
      letterSpacing,
      wordSpacing,
    );
  }
}

class _QuranMeasureCache {
  final Map<_QuranMeasureKey, double> heights = <_QuranMeasureKey, double>{};
}

final Expando<_QuranMeasureCache> _quranMeasureCaches =
    Expando<_QuranMeasureCache>('quran-measure-cache');

_QuranMeasureCache _measureCacheFor(QuranData data) {
  return _quranMeasureCaches[data] ??= _QuranMeasureCache();
}

/// قياس ارتفاع محتوى صفحة واحدة بالحجم [fontSize] دون بناء واجهة.
///
/// يُستخدم لحساب أبعاد الورقة عند العرض والتمرير؛ القياس مطابق تمامًا للرسم
/// في [QuranPageSheet] ولا يغيّر النص ولا يخفض حجم الخط.
double measureQuranPageHeight({
  required QuranData data,
  required int page,
  required double contentWidth,
  required double fontSize,
  TextStyle? baseStyle,
  TextScaler textScaler = TextScaler.noScaling,
  Locale? locale,
  TextHeightBehavior? textHeightBehavior,
  bool boldText = false,
  double? lineHeightScaleFactor,
  double? letterSpacing,
  double? wordSpacing,
}) {
  if (contentWidth <= 0) {
    return 0;
  }
  final TextStyle resolvedBaseStyle = baseStyle ?? const TextStyle();
  final _QuranMeasureKey key = _QuranMeasureKey(
    page: page,
    width: contentWidth,
    fontSize: fontSize,
    baseStyle: resolvedBaseStyle,
    textScaler: textScaler,
    locale: locale,
    textHeightBehavior: textHeightBehavior,
    boldText: boldText,
    lineHeightScaleFactor: lineHeightScaleFactor,
    letterSpacing: letterSpacing,
    wordSpacing: wordSpacing,
  );
  final _QuranMeasureCache cache = _measureCacheFor(data);
  final double? cached = cache.heights[key];
  if (cached != null) {
    return cached;
  }
  final _QuranPageDataCache pageCache = _pageDataCache(data);
  final double height = _measurePageHeight(
    cache: pageCache,
    plan: pageCache.planOf(page),
    width: contentWidth,
    fontSize: fontSize,
    baseStyle: resolvedBaseStyle,
    textScaler: textScaler,
    locale: locale,
    textHeightBehavior: textHeightBehavior,
    boldText: boldText,
    lineHeightScaleFactor: lineHeightScaleFactor,
    letterSpacing: letterSpacing,
    wordSpacing: wordSpacing,
  );
  if (cache.heights.length >= 4096) {
    cache.heights.clear();
  }
  cache.heights[key] = height;
  return height;
}

/// قياس الارتفاع الطبيعي لورقة صفحة كاملة (محتوى + إطار + تذييل) بالحجم المطلوب.
double measureQuranPagePaperHeight({
  required QuranData data,
  required int page,
  required double pageWidth,
  required double fontSize,
  TextStyle? baseStyle,
  TextScaler textScaler = TextScaler.noScaling,
  Locale? locale,
  TextHeightBehavior? textHeightBehavior,
  bool boldText = false,
  double? lineHeightScaleFactor,
  double? letterSpacing,
  double? wordSpacing,
}) {
  final double contentWidth = quranPageContentWidthFor(pageWidth);
  if (contentWidth <= 0 || fontSize <= 0) {
    return quranPageVerticalChrome;
  }
  final double contentHeight = measureQuranPageHeight(
    data: data,
    page: page,
    contentWidth: contentWidth,
    fontSize: fontSize,
    baseStyle: baseStyle,
    textScaler: textScaler,
    locale: locale,
    textHeightBehavior: textHeightBehavior,
    boldText: boldText,
    lineHeightScaleFactor: lineHeightScaleFactor,
    letterSpacing: letterSpacing,
    wordSpacing: wordSpacing,
  );
  return contentHeight + quranPageVerticalChrome;
}

/// يُعيد حجم الخط المطلوب كما هو دون أي تصغير تلقائي.
///
/// أُبقيت الدالة للتوافق مع النداءات السابقة؛ لم يعد هناك سقف موحّد يفرض
/// تصغير الخط لأن الصفحات الطويلة تتمدد وتُمرَّر بدل ضغط النص.
double resolveQuranEffectiveFontSize({
  required QuranData data,
  required double contentWidth,
  required double contentHeight,
  required double requestedFontSize,
  TextStyle? baseStyle,
  TextScaler textScaler = TextScaler.noScaling,
  Locale? locale,
  TextHeightBehavior? textHeightBehavior,
}) {
  return requestedFontSize;
}

class _VerticalLayoutKey {
  const _VerticalLayoutKey({
    required this.viewportWidth,
    required this.viewportHeight,
    required this.fontSize,
    required this.horizontalMargin,
    required this.verticalMargin,
    required this.baseStyle,
    required this.textScaler,
    required this.locale,
    required this.textHeightBehavior,
    required this.boldText,
    required this.lineHeightScaleFactor,
    required this.letterSpacing,
    required this.wordSpacing,
  });

  final double viewportWidth;
  final double viewportHeight;
  final double fontSize;
  final double horizontalMargin;
  final double verticalMargin;
  final TextStyle baseStyle;
  final TextScaler textScaler;
  final Locale? locale;
  final TextHeightBehavior? textHeightBehavior;
  final bool boldText;
  final double? lineHeightScaleFactor;
  final double? letterSpacing;
  final double? wordSpacing;

  @override
  bool operator ==(Object other) {
    return other is _VerticalLayoutKey &&
        other.viewportWidth == viewportWidth &&
        other.viewportHeight == viewportHeight &&
        other.fontSize == fontSize &&
        other.horizontalMargin == horizontalMargin &&
        other.verticalMargin == verticalMargin &&
        other.baseStyle == baseStyle &&
        other.textScaler == textScaler &&
        other.locale == locale &&
        other.textHeightBehavior == textHeightBehavior &&
        other.boldText == boldText &&
        other.lineHeightScaleFactor == lineHeightScaleFactor &&
        other.letterSpacing == letterSpacing &&
        other.wordSpacing == wordSpacing;
  }

  @override
  int get hashCode {
    return Object.hash(
      viewportWidth,
      viewportHeight,
      fontSize,
      horizontalMargin,
      verticalMargin,
      baseStyle,
      textScaler,
      locale,
      textHeightBehavior,
      boldText,
      lineHeightScaleFactor,
      letterSpacing,
      wordSpacing,
    );
  }
}

class _VerticalLayoutCache {
  final Map<_VerticalLayoutKey, QuranVerticalPageLayout> layouts =
      <_VerticalLayoutKey, QuranVerticalPageLayout>{};
}

final Expando<_VerticalLayoutCache> _verticalLayoutCaches =
    Expando<_VerticalLayoutCache>('quran-vertical-layout-cache');

/// تخطيط القائمة الرأسية المتصلة لصفحات المصحف.
///
/// كل صفحة قصيرة تأخذ ارتفاع الشاشة كاملًا على الأقل، أما الصفحة الطويلة
/// فتأخذ ارتفاعها الطبيعي بالحجم المطلوب دون ضغط أو قص. تُحسب مواضع بدايات
/// الصفحات تراكميًا وتُخزَّن مؤقتًا لتستخدمها فيزياء السحب والتمرير التلقائي
/// في التثبيت على حدود الصفحات وعدم تجاوز صفحة واحدة في السحبة الواحدة.
class QuranVerticalPageLayout {
  QuranVerticalPageLayout._({
    required this.data,
    required this.viewportWidth,
    required this.viewportHeight,
    required this.fontSize,
    required this.horizontalMargin,
    required this.verticalMargin,
    required this.baseStyle,
    required this.textScaler,
    required this.locale,
    required this.textHeightBehavior,
    required this.boldText,
    required this.lineHeightScaleFactor,
    required this.letterSpacing,
    required this.wordSpacing,
  });

  final QuranData data;
  final double viewportWidth;
  final double viewportHeight;
  final double fontSize;
  final double horizontalMargin;
  final double verticalMargin;
  final TextStyle baseStyle;
  final TextScaler textScaler;
  final Locale? locale;
  final TextHeightBehavior? textHeightBehavior;
  final bool boldText;
  final double? lineHeightScaleFactor;
  final double? letterSpacing;
  final double? wordSpacing;

  final Map<int, double> _heights = <int, double>{};
  final List<double> _offsets = <double>[0];
  double _extraHeightSum = 0;

  int get pageCount => data.pageCount;

  /// عرض ورقة الصفحة داخل القائمة (مطابق لحساب `_buildPageItem`).
  double get pageWidth {
    return math.min(
      math.max(0, viewportWidth - horizontalMargin * 2),
      560.0,
    );
  }

  /// أقل ارتفاع ممكن لعنصر الصفحة: ارتفاع الشاشة، أو 60 بكسل للورقة مع
  /// هوامشها الرأسية إن كانت الشاشة أصغر من ذلك.
  double get _shortItemHeight {
    return math.max(viewportHeight, 60.0 + verticalMargin * 2);
  }

  double itemHeight(int page) {
    final int safePage = page.clamp(1, pageCount);
    final double? cached = _heights[safePage];
    if (cached != null) {
      return cached;
    }
    final double paperHeight = measureQuranPagePaperHeight(
      data: data,
      page: safePage,
      pageWidth: pageWidth,
      fontSize: fontSize,
      baseStyle: baseStyle,
      textScaler: textScaler,
      locale: locale,
      textHeightBehavior: textHeightBehavior,
      boldText: boldText,
      lineHeightScaleFactor: lineHeightScaleFactor,
      letterSpacing: letterSpacing,
      wordSpacing: wordSpacing,
    );
    final double innerAvailable = _shortItemHeight - verticalMargin * 2;
    final double height;
    if (paperHeight <= innerAvailable + 0.01) {
      height = _shortItemHeight;
    } else {
      height =
          paperHeight + quranPageLongHeightSafety + verticalMargin * 2;
    }
    _heights[safePage] = height;
    _extraHeightSum += height - _shortItemHeight;
    return height;
  }

  /// قياس صفحة واحدة مسبقًا (مثل الصفحة الهدف عند الانتقال المباشر إليها).
  void ensureMeasured(int page) {
    itemHeight(page);
  }

  /// موضع بداية سورة داخل عنصر صفحتها في القائمة الرأسية.
  ///
  /// السورة التي تبدأ في منتصف صفحة مشتركة (مثل يوسف في صفحة 235 بعد
  /// نهاية هود) لا يكفي الانتقال إلى أول الصفحة لعرض بدايتها؛ هذا الموضع
  /// ينزل بالتمرير إلى مستطيل بداية السورة نفسه. صفر إن بدأت السورة في
  /// أول الصفحة أو لم تبدأ فيها.
  double offsetOfSurahStartInPage(int page, int surahNumber) {
    final int safePage = page.clamp(1, pageCount);
    final _QuranPagePlan plan = _pageDataCache(data).planOf(safePage);
    final int targetIndex = plan.sections.indexWhere(
      (_QuranSectionPlan sectionPlan) =>
          sectionPlan.section.startsSurah &&
          sectionPlan.section.surahNumber == surahNumber,
    );
    if (targetIndex <= 0) {
      return 0;
    }
    double height = _pageHeaderBlockHeight;
    for (int index = 0; index < targetIndex; index++) {
      if (index > 0) {
        height += _sectionVerticalSpacing;
      }
      height += _measureSectionHeight(
        sectionPlan: plan.sections[index],
        width: quranPageContentWidthFor(pageWidth),
        fontSize: fontSize,
        baseStyle: baseStyle,
        textScaler: textScaler,
        locale: locale,
        textHeightBehavior: textHeightBehavior,
        boldText: boldText,
        lineHeightScaleFactor: lineHeightScaleFactor,
        letterSpacing: letterSpacing,
        wordSpacing: wordSpacing,
      );
    }
    height += _sectionVerticalSpacing;
    const double topChrome =
        _pageOuterBorderWidth +
        _pageOuterPadding +
        _pageInnerBorderWidth +
        _pageContentPaddingTop;
    return verticalMargin + topChrome + height;
  }

  /// هل تتجاوز الصفحة شاشة كاملة بالحجم المطلوب؟
  bool isLongPage(int page) {
    return itemHeight(page) > _shortItemHeight + 0.5;
  }

  void _ensureOffsetIndex(int index) {
    while (_offsets.length <= index && _offsets.length <= pageCount) {
      final int itemIndex = _offsets.length - 1;
      _offsets.add(_offsets.last + itemHeight(itemIndex + 1));
    }
  }

  /// موضع بداية الصفحة [page] (رقم يبدأ من 1) داخل القائمة.
  double startOfPage(int page) {
    final int safePage = page.clamp(1, pageCount);
    _ensureOffsetIndex(safePage - 1);
    return _offsets[safePage - 1];
  }

  /// موضع نهاية الصفحة [page] داخل القائمة.
  double endOfPage(int page) {
    final int safePage = page.clamp(1, pageCount);
    _ensureOffsetIndex(safePage);
    return _offsets[safePage];
  }

  double get totalExtent {
    _ensureOffsetIndex(pageCount);
    return _offsets[pageCount];
  }

  /// امتداد إجمالي تقريبي دقيق للصفحات التي قيست فقط، ويقدّر كل صفحة لم تُقَس
  /// بعد بأقل ارتفاع ممكن (ارتفاع الشاشة) فلا يُفرض قياس الصفحات الـ604 كلها
  /// عند فتح القائمة، ويتحول تلقائيًا إلى المجموع الدقيق عند قياس كل الصفحات.
  double get estimatedTotalExtent {
    return _shortItemHeight * pageCount + _extraHeightSum;
  }

  /// رقم الصفحة التي يقع موضع بدايتها عند [offset] أو قبلها.
  ///
  /// تُبنى حدود الصفحات عند الحاجة فقط ثم يُستخدم بحث ثنائي على الحدود
  /// المعروفة بدل المرور على كل الصفحات في كل حدث تمرير.
  int pageAtOffset(double offset) {
    if (offset <= 0 || pageCount <= 1) {
      return 1;
    }
    double last = _offsets.isEmpty ? 0 : _offsets.last;
    while (_offsets.length <= pageCount && last <= offset) {
      final int boundary = _offsets.length;
      _ensureOffsetIndex(boundary);
      final double nextLast = _offsets[boundary];
      if (nextLast <= last) {
        break;
      }
      last = nextLast;
    }
    final int maxBoundary = math.min(_offsets.length - 1, pageCount);
    // أعظم حدّ بداية صفحة لا يتجاوز الموضع (مع هامش التقريب المستخدم سابقًا).
    int low = 0;
    int high = maxBoundary;
    while (low < high) {
      final int middle = (low + high + 1) >> 1;
      if (_offsets[middle] <= offset + 0.0001) {
        low = middle;
      } else {
        high = middle - 1;
      }
    }
    return math.min(low + 1, pageCount);
  }

  /// حدّ أعلى سريع لإجمالي ارتفاع القائمة عند الحاجة إلى امتداد للتمرير
  /// قبل قياس الصفحات غير المعروضة؛ لا يفرض قياس كل الصفحات دفعة واحدة.
  double get extentUpperBound {
    final double? cached = _extentUpperBound;
    if (cached != null) {
      return cached;
    }
    final double scaledFont = math.max(1.0, textScaler.scale(fontSize));
    final double effectiveLineHeight = math.max(
      1.0,
      lineHeightScaleFactor ?? _ayahLineHeight,
    );
    final double lineHeightBound =
        scaledFont * effectiveLineHeight * 1.7 +
        8 +
        math.max(0.0, letterSpacing ?? 0) * 2;
    int maxChars = 0;
    int maxAyahs = 0;
    for (int page = 1; page <= pageCount; page++) {
      final int start = data.ayahMap.startOfPage(page);
      final int end = data.ayahMap.endOfPage(page);
      int chars = 0;
      for (int index = start; index <= end; index++) {
        chars += data.text.ayahText(index).length;
      }
      if (chars > maxChars) {
        maxChars = chars;
      }
      final int ayahs = end - start + 1;
      if (ayahs > maxAyahs) {
        maxAyahs = ayahs;
      }
    }
    final double pageBound =
        (maxChars + maxAyahs + 8) * lineHeightBound +
        _surahHeaderBlockHeight * 3 +
        quranPageVerticalChrome +
        quranPageLongHeightSafety +
        verticalMargin * 2 +
        64;
    final double bound = pageCount * pageBound + viewportHeight * 2;
    _extentUpperBound = bound;
    return bound;
  }

  double? _extentUpperBound;

  /// الموضع الذي يستقر عليه التمرير عند التوقف اليدوي: يبقى داخل الصفحة
  /// الطويلة حيث توقف القارئ، ويُثبَّت على أقرب حد صفحة كاملة للصفحات القصيرة.
  double settleOffsetFor(double offset, double maxScrollExtent) {
    final double max = math.max(0.0, maxScrollExtent);
    final double clamped = offset.clamp(0.0, max).toDouble();
    if (clamped <= 0.0001 || clamped >= max - 0.0001) {
      return clamped;
    }
    final int page = pageAtOffset(clamped);
    if (isLongPage(page)) {
      return clamped;
    }
    final double start = startOfPage(page);
    final double end = math.min(endOfPage(page), max);
    if ((clamped - start).abs() <= 0.0001 ||
        (end - clamped).abs() <= 0.0001) {
      return clamped;
    }
    return clamped - start < end - clamped ? start : end;
  }
}

/// يُعيد تخطيط القائمة الرأسية المناسب للأبعاد والنمط الحاليين مع تخزينه
/// مؤقتًا حتى لا تُعاد قياسات الصفحات في كل إعادة بناء.
QuranVerticalPageLayout quranVerticalPageLayoutFor({
  required QuranData data,
  required double viewportWidth,
  required double viewportHeight,
  required double fontSize,
  required double horizontalMargin,
  required double verticalMargin,
  TextStyle? baseStyle,
  TextScaler textScaler = TextScaler.noScaling,
  Locale? locale,
  TextHeightBehavior? textHeightBehavior,
  bool boldText = false,
  double? lineHeightScaleFactor,
  double? letterSpacing,
  double? wordSpacing,
}) {
  final TextStyle resolvedBaseStyle = baseStyle ?? const TextStyle();
  final _VerticalLayoutKey key = _VerticalLayoutKey(
    viewportWidth: viewportWidth,
    viewportHeight: viewportHeight,
    fontSize: fontSize,
    horizontalMargin: horizontalMargin,
    verticalMargin: verticalMargin,
    baseStyle: resolvedBaseStyle,
    textScaler: textScaler,
    locale: locale,
    textHeightBehavior: textHeightBehavior,
    boldText: boldText,
    lineHeightScaleFactor: lineHeightScaleFactor,
    letterSpacing: letterSpacing,
    wordSpacing: wordSpacing,
  );
  final _VerticalLayoutCache cache =
      _verticalLayoutCaches[data] ??= _VerticalLayoutCache();
  final QuranVerticalPageLayout? existing = cache.layouts[key];
  if (existing != null) {
    return existing;
  }
  final QuranVerticalPageLayout layout = QuranVerticalPageLayout._(
    data: data,
    viewportWidth: viewportWidth,
    viewportHeight: viewportHeight,
    fontSize: fontSize,
    horizontalMargin: horizontalMargin,
    verticalMargin: verticalMargin,
    baseStyle: resolvedBaseStyle,
    textScaler: textScaler,
    locale: locale,
    textHeightBehavior: textHeightBehavior,
    boldText: boldText,
    lineHeightScaleFactor: lineHeightScaleFactor,
    letterSpacing: letterSpacing,
    wordSpacing: wordSpacing,
  );
  if (cache.layouts.length >= 16) {
    cache.layouts.clear();
  }
  cache.layouts[key] = layout;
  return layout;
}

TextStyle _mergeTextStyle(TextStyle baseStyle, TextStyle style) {
  return baseStyle.merge(style);
}

TextStyle _applyQuranTextOverrides(
  TextStyle style, {
  required bool boldText,
  required double? lineHeightScaleFactor,
  required double? letterSpacing,
  required double? wordSpacing,
}) {
  TextStyle effective = style;
  if (boldText) {
    effective = effective.merge(const TextStyle(fontWeight: FontWeight.bold));
  }
  if (lineHeightScaleFactor != null ||
      letterSpacing != null ||
      wordSpacing != null) {
    effective = effective.merge(
      TextStyle(
        height: lineHeightScaleFactor,
        letterSpacing: letterSpacing,
        wordSpacing: wordSpacing,
      ),
    );
  }
  return effective;
}

double _measurePageHeight({
  required _QuranPageDataCache cache,
  required _QuranPagePlan plan,
  required double width,
  required double fontSize,
  required TextStyle baseStyle,
  required TextScaler textScaler,
  required Locale? locale,
  required TextHeightBehavior? textHeightBehavior,
  required bool boldText,
  required double? lineHeightScaleFactor,
  required double? letterSpacing,
  required double? wordSpacing,
}) {
  double height = _pageHeaderBlockHeight;
  for (int index = 0; index < plan.sections.length; index++) {
    if (index > 0) {
      height += _sectionVerticalSpacing;
    }
    height += _measureSectionHeight(
      sectionPlan: plan.sections[index],
      width: width,
      fontSize: fontSize,
      baseStyle: baseStyle,
      textScaler: textScaler,
      locale: locale,
      textHeightBehavior: textHeightBehavior,
      boldText: boldText,
      lineHeightScaleFactor: lineHeightScaleFactor,
      letterSpacing: letterSpacing,
      wordSpacing: wordSpacing,
    );
  }
  return height;
}

double _measureSectionHeight({
  required _QuranSectionPlan sectionPlan,
  required double width,
  required double fontSize,
  required TextStyle baseStyle,
  required TextScaler textScaler,
  required Locale? locale,
  required TextHeightBehavior? textHeightBehavior,
  required bool boldText,
  required double? lineHeightScaleFactor,
  required double? letterSpacing,
  required double? wordSpacing,
}) {
  double height = 0;
  if (sectionPlan.surah != null) {
    height += _surahHeaderBlockHeight;
  }
  final QuranBasmalaSplit split = sectionPlan.split;
  if (split.hasBasmala) {
    height += _measureBasmalaHeight(
      text: split.leadingBasmala!,
      ayah: split.basmalaIsAyah ? sectionPlan.section.ayahs.first : null,
      width: width,
      fontSize: fontSize,
      baseStyle: baseStyle,
      textScaler: textScaler,
      locale: locale,
      textHeightBehavior: textHeightBehavior,
      boldText: boldText,
      lineHeightScaleFactor: lineHeightScaleFactor,
      letterSpacing: letterSpacing,
      wordSpacing: wordSpacing,
    );
    height += _basmalaVerticalSpacing;
  }
  if (sectionPlan.displayedAyahs.isNotEmpty) {
    height += _measureAyahsHeight(
      displayedAyahs: sectionPlan.displayedAyahs,
      width: width,
      fontSize: fontSize,
      baseStyle: baseStyle,
      textScaler: textScaler,
      locale: locale,
      textHeightBehavior: textHeightBehavior,
      boldText: boldText,
      lineHeightScaleFactor: lineHeightScaleFactor,
      letterSpacing: letterSpacing,
      wordSpacing: wordSpacing,
    );
  }
  return height;
}

double _measureAyahsHeight({
  required List<_RenderedAyah> displayedAyahs,
  required double width,
  required double fontSize,
  required TextStyle baseStyle,
  required TextScaler textScaler,
  required Locale? locale,
  required TextHeightBehavior? textHeightBehavior,
  required bool boldText,
  required double? lineHeightScaleFactor,
  required double? letterSpacing,
  required double? wordSpacing,
}) {
  final TextStyle style = _applyQuranTextOverrides(
    _mergeTextStyle(
      baseStyle,
      TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w600,
        height: _ayahLineHeight,
      ),
    ),
    boldText: boldText,
    lineHeightScaleFactor: lineHeightScaleFactor,
    letterSpacing: letterSpacing,
    wordSpacing: wordSpacing,
  );
  final List<InlineSpan> children = <InlineSpan>[];
  final List<PlaceholderDimensions> placeholders = <PlaceholderDimensions>[];
  for (final _RenderedAyah displayed in displayedAyahs) {
    children.add(TextSpan(text: displayed.text));
    final Size badgeSize = _ayahBadgeSize(
      number: displayed.ayah.ayahNumber,
      fontSize: fontSize,
      textScaler: textScaler,
    );
    placeholders.add(
      PlaceholderDimensions(
        size: badgeSize,
        alignment: PlaceholderAlignment.middle,
      ),
    );
    children.add(
      const WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: SizedBox.shrink(),
      ),
    );
    children.add(const TextSpan(text: ' '));
  }

  final TextPainter painter = TextPainter(
    text: TextSpan(style: style, children: children),
    textAlign: TextAlign.justify,
    textDirection: TextDirection.rtl,
    textScaler: textScaler,
    locale: locale,
    textHeightBehavior: textHeightBehavior,
  );
  painter.setPlaceholderDimensions(placeholders);
  painter.layout(maxWidth: width);
  final double height = painter.height;
  painter.dispose();
  return height;
}

double _measureBasmalaHeight({
  required String text,
  required QuranAyah? ayah,
  required double width,
  required double fontSize,
  required TextStyle baseStyle,
  required TextScaler textScaler,
  required Locale? locale,
  required TextHeightBehavior? textHeightBehavior,
  required bool boldText,
  required double? lineHeightScaleFactor,
  required double? letterSpacing,
  required double? wordSpacing,
}) {
  final TextStyle style = _applyQuranTextOverrides(
    _mergeTextStyle(
      baseStyle,
      TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        height: _basmalaLineHeight,
      ),
    ),
    boldText: boldText,
    lineHeightScaleFactor: lineHeightScaleFactor,
    letterSpacing: letterSpacing,
    wordSpacing: wordSpacing,
  );
  final TextPainter painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textAlign: TextAlign.center,
    textDirection: TextDirection.rtl,
    textWidthBasis: TextWidthBasis.longestLine,
    textScaler: textScaler,
    locale: locale,
    textHeightBehavior: textHeightBehavior,
  );
  painter.layout(maxWidth: double.infinity);
  final double textHeight = painter.height;
  painter.dispose();
  if (ayah == null) {
    return textHeight;
  }
  final Size badgeSize = _ayahBadgeSize(
    number: ayah.ayahNumber,
    fontSize: fontSize,
    textScaler: textScaler,
  );
  return math.max(textHeight, badgeSize.height);
}

/// صفحة مصحف بإطار ذهبي تعرض النص العثماني الكامل للصفحة دون قص.
///
/// يُبنى محتوى الصفحة من خريطة الآيات والنص العثماني المحمّلين عبر
/// [QuranRepository] دون أي تعديل على نص الآيات. تُعرض البسملة في سطر مستقل
/// قبل آيات كل سورة تبدأ بها، ويُعرض هيدرا السورة (بيانات الجزء والحزب والنوع
/// وعدد الآيات) داخل الصفحة عند بداية كل سورة. يُستخدم حجم الخط المطلوب كما
/// هو: الصفحة القصيرة تملأ ارتفاع المساحة المتاحة، والطويلة تتمدد ويُمرَّر
/// داخلها رأسيًا عند حصرها في ارتفاع محدد بدل تصغير النص أو قصّه.
class QuranPageSheet extends StatelessWidget {
  const QuranPageSheet({
    required this.data,
    required this.page,
    this.surahOverride,
    required this.paletteIndex,
    required this.fontSize,
    this.scrollController,
    this.onAyahTap,
    super.key,
  });

  final QuranData data;
  final int page;

  /// محفوظ للتوافق مع نداءات الفهرس القديمة، ولا يغيّر المحتوى المعروض.
  final SurahInfo? surahOverride;

  final int paletteIndex;
  final double fontSize;

  /// متحكم التمرير الرأسي الداخلي عندما تُعرض الصفحة داخل ارتفاع محدد
  /// ويتجاوز محتواها ذلك الارتفاع (يُستخدم في الوضع الأفقي والتمرير التلقائي).
  final ScrollController? scrollController;

  /// الضغط على آية لفتح تفسيرها، إن وُجد.
  final QuranAyahTapCallback? onAyahTap;

  @override
  Widget build(BuildContext context) {
    final QuranPagePalette palette = QuranPagePalette.byIndex(paletteIndex);
    final _QuranPageDataCache cache = _pageDataCache(data);
    final _QuranPagePlan plan = cache.planOf(page);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double width = constraints.hasBoundedWidth
              ? constraints.maxWidth
              : 0;
          final TextStyle baseStyle = DefaultTextStyle.of(context).style;
          final TextScaler textScaler = MediaQuery.textScalerOf(context);
          final Locale? locale = Localizations.maybeLocaleOf(context);
          final TextHeightBehavior? textHeightBehavior =
              DefaultTextStyle.of(context).textHeightBehavior ??
              DefaultTextHeightBehavior.maybeOf(context);
          final bool boldText = MediaQuery.boldTextOf(context);
          final double? lineHeightScaleFactor =
              MediaQuery.maybeLineHeightScaleFactorOverrideOf(context);
          final double? letterSpacing =
              MediaQuery.maybeLetterSpacingOverrideOf(context);
          final double? wordSpacing =
              MediaQuery.maybeWordSpacingOverrideOf(context);
          final double naturalHeight = measureQuranPagePaperHeight(
            data: data,
            page: page,
            pageWidth: width,
            fontSize: fontSize,
            baseStyle: baseStyle,
            textScaler: textScaler,
            locale: locale,
            textHeightBehavior: textHeightBehavior,
            boldText: boldText,
            lineHeightScaleFactor: lineHeightScaleFactor,
            letterSpacing: letterSpacing,
            wordSpacing: wordSpacing,
          );
          final Widget paper = _QuranPagePaper(
            cache: cache,
            plan: plan,
            palette: palette,
            fontSize: fontSize,
            onAyahTap: onAyahTap,
          );

          if (constraints.hasBoundedHeight) {
            final double availableHeight = constraints.maxHeight;
            if (naturalHeight > availableHeight + 0.01) {
              // الصفحة أطول من المساحة المحددة: تتمدد كاملة ويُمرَّر داخلها
              // رأسيًا بالحجم نفسه دون أي تصغير أو قص.
              return SizedBox(
                width: width,
                height: availableHeight,
                child: SingleChildScrollView(
                  key: ValueKey<String>('quran-page-scroll-$page'),
                  controller: scrollController,
                  primary: false,
                  child: SizedBox(
                    width: width,
                    height: naturalHeight + quranPageLongHeightSafety,
                    child: paper,
                  ),
                ),
              );
            }
            return SizedBox(
              width: width,
              height: availableHeight,
              child: paper,
            );
          }

          return SizedBox(
            width: constraints.hasBoundedWidth ? width : null,
            height: naturalHeight,
            child: paper,
          );
        },
      ),
    );
  }
}

class _QuranPagePaper extends StatelessWidget {
  const _QuranPagePaper({
    required this.cache,
    required this.plan,
    required this.palette,
    required this.fontSize,
    this.onAyahTap,
  });

  final _QuranPageDataCache cache;
  final _QuranPagePlan plan;
  final QuranPagePalette palette;
  final double fontSize;
  final QuranAyahTapCallback? onAyahTap;

  @override
  Widget build(BuildContext context) {
    final int pageNumber = plan.content.page;
    final Widget footer = SizedBox(
      height: quranPageFooterHeight,
      child: Column(
        children: <Widget>[
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 18),
            height: 1,
            color: AppColors.gold.withAlpha(120),
          ),
          Expanded(
            child: Center(
              child: Text(
                '- ${quranArabicDigits(pageNumber)} -',
                key: ValueKey<String>('quran-page-number-$pageNumber'),
                textScaler: TextScaler.noScaling,
                maxLines: 1,
                style: TextStyle(
                  color: palette.ink,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.gold, width: 2.5),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      padding: const EdgeInsets.all(4),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.gold.withAlpha(150)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  _pageContentPaddingHorizontal,
                  _pageContentPaddingTop,
                  _pageContentPaddingHorizontal,
                  _pageContentPaddingBottom,
                ),
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints contentBox) {
                    final double contentWidth = contentBox.hasBoundedWidth
                        ? contentBox.maxWidth
                        : 0.0;
                    // تُعطى أعمدة المحتوى ارتفاعًا غير محدود داخل مساحة الصفحة
                    // حتى لا يظهر شريط تجاوز أصفر إذا اختلفت مقاييس الخط على
                    // الجهاز عن القياس؛ يبقى القص عند إطار الورقة فقط، والقياس
                    // الدقيق مع هامش الأمان يضمن ظهور كل آية كاملة دون قص.
                    return SizedBox(
                      key: ValueKey<String>(
                        'quran-page-content-$pageNumber',
                      ),
                      width: contentWidth,
                      height: contentBox.hasBoundedHeight
                          ? contentBox.maxHeight
                          : null,
                      child: OverflowBox(
                        alignment: Alignment.topCenter,
                        minWidth: 0,
                        maxWidth: contentWidth,
                        minHeight: 0,
                        maxHeight: double.infinity,
                        child: SizedBox(
                          width: contentWidth,
                          child: _buildSections(fontSize),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            footer,
          ],
        ),
      ),
    );
  }

  Widget _buildSections(double effectiveFontSize) {
    final List<Widget> children = <Widget>[
      _SurahInlineHeader(
        key: ValueKey<String>('quran-surah-header-${plan.headerSurah.number}'),
        surah: plan.headerSurah,
        juz: plan.headerJuz,
        hizb: plan.headerHizb,
        palette: palette,
      ),
      const SizedBox(height: _pageHeaderGap),
    ];
    for (int index = 0; index < plan.sections.length; index++) {
      final _QuranSectionPlan sectionPlan = plan.sections[index];
      if (index > 0) {
        children.add(const SizedBox(height: _sectionVerticalSpacing));
      }

      final SurahInfo? surah = sectionPlan.surah;
      if (surah != null) {
        children.add(
          _SurahMetaHeader(
            key: ValueKey<String>('quran-surah-meta-${surah.number}'),
            surah: surah,
          ),
        );
        children.add(const SizedBox(height: _surahMetaBottomSpacing));
      }

      final QuranBasmalaSplit split = sectionPlan.split;
      if (split.hasBasmala) {
        final QuranAyah firstAyah = sectionPlan.section.ayahs.first;
        final QuranAyah? basmalaAyah = split.basmalaIsAyah ? firstAyah : null;
        children.add(
          GestureDetector(
            onTap: basmalaAyah == null || onAyahTap == null
                ? null
                : () => onAyahTap!(basmalaAyah),
            child: _BasmalaLine(
            key: ValueKey<String>(
              'quran-basmala-${sectionPlan.section.surahNumber}',
            ),
            surahNumber: sectionPlan.section.surahNumber,
            text: split.leadingBasmala!,
            palette: palette,
            fontSize: effectiveFontSize,
            ayah: basmalaAyah,
            ),
          ),
        );
        children.add(const SizedBox(height: _basmalaVerticalSpacing));
      }

      if (sectionPlan.displayedAyahs.isNotEmpty) {
        children.add(
          _SectionAyahs(
            displayedAyahs: sectionPlan.displayedAyahs,
            palette: palette,
            fontSize: effectiveFontSize,
            onAyahTap: onAyahTap,
          ),
        );
      }
    }
    return Column(
      key: ValueKey<String>('quran-page-sections-${plan.content.page}'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

/// الهيدر العلوي لبداية السورة داخل الصفحة: بلون الصفحة مع خط ذهبي علوي
/// وخط سفلي خفيف تتوسطه زخرفة صغيرة، ونص ذهبي يضم الجزء والسورة والحزب.
class _SurahInlineHeader extends StatelessWidget {
  const _SurahInlineHeader({
    required this.surah,
    required this.juz,
    required this.hizb,
    required this.palette,
    super.key,
  });

  final SurahInfo surah;
  final int juz;
  final int hizb;
  final QuranPagePalette palette;

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final bool isArabic = strings.isArabic;
    final String surahLabel = isArabic
        ? 'سورة ${surah.nameAr}'
        : 'Surah ${surah.nameEn}';
    const TextStyle sideStyle = TextStyle(
      color: Colors.white,
      fontSize: 16,
      fontWeight: FontWeight.w800,
      height: 1.2,
    );
    const TextStyle centerStyle = TextStyle(
      color: Colors.white,
      fontSize: 17,
      fontWeight: FontWeight.w800,
      height: 1.2,
    );
    return Container(
      height: _pageHeaderHeight,
      decoration: BoxDecoration(
        color: AppColors.lightCountdownUnit,
        border: Border(
          top: const BorderSide(color: AppColors.gold, width: 1.1),
          bottom: BorderSide(color: AppColors.gold.withAlpha(120), width: 1),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Text(
                  isArabic ? 'الجزء ${quranArabicDigits(juz)}' : strings.juzLabel(juz),
                  key: ValueKey<String>('quran-surah-juz-${surah.number}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  textScaler: TextScaler.noScaling,
                  style: sideStyle,
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  surahLabel,
                  key: ValueKey<String>('quran-surah-name-${surah.number}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  textScaler: TextScaler.noScaling,
                  style: centerStyle,
                ),
              ),
              Expanded(
                child: Text(
                  isArabic ? 'الحزب ${quranArabicDigits(hizb)}' : strings.hizbLabel(hizb),
                  key: ValueKey<String>('quran-surah-hizb-${surah.number}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.left,
                  textScaler: TextScaler.noScaling,
                  style: sideStyle,
                ),
              ),
            ],
          ),
          Positioned(
            bottom: -4,
            child: Container(
              color: AppColors.lightCountdownUnit,
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Text(
                '❖',
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  color: AppColors.gold.withAlpha(170),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  height: 1.0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// المستطيل الأخضر بإطار ذهبي تحت هيدر بداية السورة: النوع، واسم السورة
/// بالأبيض بين رمزين إسلاميين صغيرين، وعدد آياتها.
class _SurahMetaSymbol extends StatelessWidget {
  const _SurahMetaSymbol();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 24,
      height: 24,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '۞',
          maxLines: 1,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            color: AppColors.gold,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            height: 1.0,
          ),
        ),
      ),
    );
  }
}

class _SurahMetaHeader extends StatelessWidget {
  const _SurahMetaHeader({required this.surah, super.key});

  final SurahInfo surah;

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final bool isArabic = strings.isArabic;
    final String name = isArabic ? 'سورة ${surah.nameAr}' : surah.nameEn;
    final String typeLabel = strings.surahType(surah.isMeccan);
    final String ayahLabel = isArabic
        ? 'آياتها ${quranArabicDigits(surah.ayahCount)}'
        : 'Verses ${surah.ayahCount}';
    const TextStyle sideStyle = TextStyle(
      color: AppColors.cream,
      fontSize: 15,
      fontWeight: FontWeight.w700,
      height: 1.2,
    );
    return Container(
      height: _surahMetaHeight,
      decoration: BoxDecoration(
        color: AppColors.emerald,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.gold, width: 1.2),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            flex: 4,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                typeLabel,
                key: ValueKey<String>('quran-surah-type-${surah.number}'),
                maxLines: 1,
                softWrap: false,
                textScaler: TextScaler.noScaling,
                style: sideStyle,
              ),
            ),
          ),
          Expanded(
            flex: 7,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const _SurahMetaSymbol(),
                const SizedBox(width: 3),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                    name,
                    key: ValueKey<String>(
                      'quran-surah-meta-name-${surah.number}',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                    ),
                  ),
                ),
                const SizedBox(width: 3),
                const _SurahMetaSymbol(),
              ],
            ),
          ),
          Expanded(
            flex: 4,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                ayahLabel,
                key: ValueKey<String>(
                  'quran-surah-ayah-count-${surah.number}',
                ),
                maxLines: 1,
                softWrap: false,
                textScaler: TextScaler.noScaling,
                style: sideStyle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BasmalaLine extends StatelessWidget {
  const _BasmalaLine({
    required this.surahNumber,
    required this.text,
    required this.palette,
    required this.fontSize,
    this.ayah,
    super.key,
  });

  final int surahNumber;
  final String text;
  final QuranPagePalette palette;
  final double fontSize;

  /// تُرفق شارة رقم الآية فقط عندما تكون البسملة نفسها آية (الفاتحة).
  final QuranAyah? ayah;

  @override
  Widget build(BuildContext context) {
    final QuranAyah? ayah = this.ayah;
    return SizedBox(
      width: double.infinity,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Text(
              text,
            key: ayah == null
                ? ValueKey<String>('quran-basmala-text-$surahNumber')
                : ValueKey<String>(
                    'quran-basmala-text-${ayah.surahNumber}-${ayah.ayahNumber}',
                  ),
            textAlign: TextAlign.center,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              color: palette.ink,
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              height: _basmalaLineHeight,
            ),
          ),
          if (ayah != null) ...<Widget>[
            const SizedBox(width: 4),
            _AyahNumberBadge(
              key: ValueKey<String>(
                'quran-ayah-number-${ayah.surahNumber}-${ayah.ayahNumber}',
              ),
              number: ayah.ayahNumber,
              palette: palette,
              fontSize: fontSize,
            ),
          ],
        ],
        ),
      ),
    );
  }
}

class _SectionAyahs extends StatefulWidget {
  const _SectionAyahs({
    required this.displayedAyahs,
    required this.palette,
    required this.fontSize,
    this.onAyahTap,
  });

  final List<_RenderedAyah> displayedAyahs;
  final QuranPagePalette palette;
  final double fontSize;
  final QuranAyahTapCallback? onAyahTap;

  @override
  State<_SectionAyahs> createState() => _SectionAyahsState();
}

class _SectionAyahsState extends State<_SectionAyahs> {
  final List<TapGestureRecognizer> _recognizers = <TapGestureRecognizer>[];

  @override
  void dispose() {
    for (final TapGestureRecognizer recognizer in _recognizers) {
      recognizer.dispose();
    }
    super.dispose();
  }

  TapGestureRecognizer? _recognizerFor(QuranAyah ayah) {
    final QuranAyahTapCallback? callback = widget.onAyahTap;
    if (callback == null) return null;
    final TapGestureRecognizer recognizer = TapGestureRecognizer()
      ..onTap = () => callback(ayah);
    _recognizers.add(recognizer);
    return recognizer;
  }

  @override
  Widget build(BuildContext context) {
    QuranAyahMarksService.ensureLoaded();
    return ValueListenableBuilder<int>(
      valueListenable: QuranAyahMarksService.version,
      builder: (BuildContext context, int version, Widget? child) =>
          _buildText(),
    );
  }

  Widget _buildText() {
    for (final TapGestureRecognizer recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          for (final _RenderedAyah displayed in widget.displayedAyahs)
            ...<InlineSpan>[
            TextSpan(
              text: displayed.text,
              recognizer: _recognizerFor(displayed.ayah),
              style: TextStyle(
                backgroundColor: QuranAyahMarksService.highlightColorOf(
                  displayed.ayah.surahNumber,
                  displayed.ayah.ayahNumber,
                ),
              ),
            ),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: GestureDetector(
                onTap: widget.onAyahTap == null
                    ? null
                    : () => widget.onAyahTap!(displayed.ayah),
                child: _AyahNumberBadge(
                key: ValueKey<String>(
                  'quran-ayah-number-${displayed.ayah.surahNumber}-'
                  '${displayed.ayah.ayahNumber}',
                ),
                number: displayed.ayah.ayahNumber,
                palette: widget.palette,
                fontSize: widget.fontSize,
                ),
              ),
            ),
            if (QuranAyahMarksService.hasNote(
              displayed.ayah.surahNumber,
              displayed.ayah.ayahNumber,
            ))
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: GestureDetector(
                  onTap: widget.onAyahTap == null
                      ? null
                      : () => widget.onAyahTap!(displayed.ayah),
                  child: Icon(
                    Icons.edit_rounded,
                    size: widget.fontSize * 0.55,
                    color: AppColors.gold,
                  ),
                ),
              ),
            const TextSpan(text: ' '),
          ],
        ],
      ),
      textAlign: TextAlign.justify,
      textDirection: TextDirection.rtl,
      style: TextStyle(
        color: widget.palette.ink,
        fontSize: widget.fontSize,
        fontWeight: FontWeight.w600,
        height: _ayahLineHeight,
      ),
    );
  }
}

class _AyahNumberBadge extends StatelessWidget {
  const _AyahNumberBadge({
    required this.number,
    required this.palette,
    required this.fontSize,
    super.key,
  });

  final int number;
  final QuranPagePalette palette;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final TextScaler textScaler = MediaQuery.textScalerOf(context);
    final Size size = _ayahBadgeSize(
      number: number,
      fontSize: fontSize,
      textScaler: textScaler,
    );
    return SizedBox(
      width: size.width,
      height: size.height,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _badgeHorizontalMargin),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(
            horizontal: _badgePaddingHorizontal,
            vertical: _badgePaddingVertical,
          ),
          decoration: BoxDecoration(
            color: AppColors.gold.withAlpha(26),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.gold, width: _badgeBorderWidth),
          ),
          child: Center(
            child: Text(
              quranArabicDigits(number),
              maxLines: 1,
              softWrap: false,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                color: palette.ink,
                fontSize: _badgeFontSize(fontSize),
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
