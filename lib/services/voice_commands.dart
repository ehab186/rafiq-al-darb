import 'dart:async';
import 'dart:convert';

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../l10n/app_strings.dart';
import '../models/adhkar_models.dart';
import '../screens/adhkar/adhkar_home_screen.dart';
import '../screens/about_screen.dart';
import '../screens/allah_names_screen.dart';
import '../screens/adhkar/adhkar_section_screen.dart';
import '../screens/favorites_screen.dart';
import '../screens/hadith_screen.dart';
import '../screens/hijri_calendar_screen.dart';
import '../screens/hajj_umrah_screen.dart';
import '../screens/library_screen.dart';
import '../screens/more_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/prayer_times_screen.dart';
import '../screens/qibla_screen.dart';
import '../screens/quran/quran_audio_screen.dart';
import '../screens/quran/quran_reader_screen.dart';
import '../screens/quran_radio_screen.dart';
import '../screens/ramadan_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/stories_screen.dart';
import '../screens/tasbih_screen.dart';
import '../services/adhkar_progress_service.dart';
import '../services/adhkar_share_service.dart';
import '../theme/app_colors.dart';

/// الأوامر الصوتية: أيقونة ميكروفون عائمة في كل الأقسام تفتح مستطيل
/// «اتكلم...» وتسمع الأمر وتنفذه فور التعرف عليه من النتائج الجزئية.
/// لغة التعرف تتبع لغة التطبيق المختارة في
/// شاشات التثبيت (العربية بلهجاتها والإنجليزية والفرنسية والإندونيسية
/// والتركية والأردية) حسب ما يدعمه هاتف المستخدم.
///
/// لإضافة قسم جديد لاحقًا: أضف عنصرًا واحدًا في [_commands] بكلماته
/// المفتاحية والشاشة التي يفتحها، وسيعمل صوتيًا على طول.
class VoiceCommand {
  const VoiceCommand({required this.keywords, required this.builder});

  /// كلمات مفتاحية بكل اللغات المدعومة، تُقارن بعد التطبيع.
  final List<String> keywords;
  final Widget Function(AppStrings strings) builder;
}

final List<VoiceCommand> _commands = <VoiceCommand>[
  // أبواب الأذكار المباشرة قبل قسم الأذكار العام.
  VoiceCommand(
    keywords: const <String>[
      'اذكار الصباح', 'أذكار الصباح', 'morning adhkar', 'morning azkar',
      'adhkar du matin', 'dzikir pagi', 'sabah zikirleri', 'صبح کے اذکار',
    ],
    builder: (_) =>
        const _AdhkarDirectScreen(sectionId: AdhkarSectionId.morning),
  ),
  VoiceCommand(
    keywords: const <String>[
      'اذكار المساء', 'أذكار المساء', 'evening adhkar', 'evening azkar',
      'adhkar du soir', 'dzikir petang', 'akşam zikirleri', 'شام کے اذکار',
    ],
    builder: (_) =>
        const _AdhkarDirectScreen(sectionId: AdhkarSectionId.evening),
  ),
  VoiceCommand(
    keywords: const <String>[
      'اذكار النوم', 'أذكار النوم', 'sleep adhkar', 'bedtime adhkar',
      'adhkar du sommeil', 'dzikir tidur', 'uyku zikirleri', 'سونے کے اذکار',
    ],
    builder: (_) =>
        const _AdhkarDirectScreen(sectionId: AdhkarSectionId.sleep),
  ),
  VoiceCommand(
    keywords: const <String>[
      'اذكار الاستيقاظ', 'أذكار الاستيقاظ', 'اذكار اليقظة', 'waking adhkar',
      'adhkar du réveil', 'dzikir bangun', 'uyanma zikirleri',
    ],
    builder: (_) =>
        const _AdhkarDirectScreen(sectionId: AdhkarSectionId.waking),
  ),
  VoiceCommand(
    keywords: const <String>[
      'اذكار بعد الصلاة', 'أذكار بعد الصلاة', 'اذكار الصلاة',
      'adhkar after prayer', 'dzikir setelah shalat',
      'namaz sonrası zikirler',
    ],
    builder: (_) =>
        const _AdhkarDirectScreen(sectionId: AdhkarSectionId.afterPrayer),
  ),
  VoiceCommand(
    keywords: const <String>[
      'اذكار مختارة', 'أذكار مختارة', 'selected adhkar', 'dzikir pilihan',
    ],
    builder: (_) =>
        const _AdhkarDirectScreen(sectionId: AdhkarSectionId.selected),
  ),
  VoiceCommand(
    keywords: const <String>[
      'مواقيت الصلاة', 'مواقع الصلاة', 'موقع الصلاة', 'المواقيت', 'مواقيت',
      'مواعيد الصلاة', 'اوقات الصلاة', 'أوقات الصلاة',
      'prayer times', 'horaires de prière', 'jadwal shalat',
      'namaz vakitleri', 'نماز کے اوقات',
    ],
    builder: (_) => const PrayerTimesScreen(),
  ),
  VoiceCommand(
    keywords: const <String>[
      'المصحف', 'القرآن الكريم', 'القران الكريم', 'القرآن', 'القران',
      'quran', 'coran', 'kur\'an', 'kuran', 'قرآن',
    ],
    builder: (_) => const QuranReaderScreen(),
  ),
  VoiceCommand(
    keywords: const <String>[
      'الاذكار', 'الأذكار', 'adhkar', 'azkar', 'dzikir', 'zikir', 'اذکار',
    ],
    builder: (_) => const AdhkarHomeScreen(),
  ),
  // أذكار التسبيح بالاسم قبل قسم التسبيح العام: اسم الذكر يفتح عداده.
  VoiceCommand(
    keywords: const <String>['سبحان الله', 'subhan allah', 'subhanallah'],
    builder: (_) => const TasbihScreen(initialDhikrId: 'subhan_allah'),
  ),
  VoiceCommand(
    keywords: const <String>['الحمد لله', 'alhamdu lillah', 'alhamdulillah'],
    builder: (_) => const TasbihScreen(initialDhikrId: 'alhamdu_lillah'),
  ),
  VoiceCommand(
    keywords: const <String>['الله اكبر', 'الله أكبر', 'allahu akbar'],
    builder: (_) => const TasbihScreen(initialDhikrId: 'allahu_akbar'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'لا اله الا الله', 'لا إله إلا الله', 'la ilaha illa allah',
    ],
    builder: (_) => const TasbihScreen(initialDhikrId: 'la_ilaha_illa_allah'),
  ),
  VoiceCommand(
    keywords: const <String>['استغفر الله', 'أستغفر الله', 'astaghfirullah'],
    builder: (_) => const TasbihScreen(initialDhikrId: 'astaghfirullah'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'اللهم صل على محمد', 'الصلاة على النبي', 'salawat',
    ],
    builder: (_) => const TasbihScreen(initialDhikrId: 'salawat'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'التسبيح', 'السبحة', 'سبحه', 'المسبحه', 'tasbih', 'tesbih', 'تسبیح',
    ],
    builder: (_) => const TasbihScreen(),
  ),
  VoiceCommand(
    keywords: const <String>[
      'اتجاه القبلة', 'القبلة', 'qibla', 'qibla direction', 'kıble', 'قبلہ',
    ],
    builder: (_) => const QiblaScreen(),
  ),
  // فروع قسم التقويم الهجري بالاسم قبل القسم العام.
  VoiceCommand(
    keywords: const <String>[
      'محول التاريخ', 'تحويل التاريخ', 'حول التاريخ', 'حوّل التاريخ',
      'من هجري الى ميلادي', 'من هجري إلى ميلادي',
      'من ميلادي الى هجري', 'من ميلادي إلى هجري',
      'date converter', 'convert date',
    ],
    builder: (_) =>
        const HijriCalendarScreen(initialSection: 'converter'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'مناسبات الشهر', 'المناسبات الاسلامية', 'المناسبات الإسلامية',
      'مناسبات اسلامية', 'مناسبات إسلامية',
      'islamic occasions', 'occasions of the month',
    ],
    builder: (_) =>
        const HijriCalendarScreen(initialSection: 'occasions'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'التقويم الهجري', 'التقويم', 'الهجري', 'التاريخ الهجري',
      'hijri calendar', 'calendrier hégirien',
      'kalender hijriah', 'hicri takvim', 'ہجری کیلنڈر',
    ],
    builder: (_) => const HijriCalendarScreen(),
  ),
  // فروع قسم القصص بالاسم قبل القسم العام وقبل سورة القصص.
  VoiceCommand(
    keywords: const <String>[
      'قصص الانبياء والمرسلين', 'قصص الأنبياء والمرسلين', 'قصص الانبياء',
      'قصص الأنبياء', 'الانبياء والمرسلين', 'stories of the prophets',
    ],
    builder: (_) => const StoriesScreen(initialCategoryId: 'prophets'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'الصحابة والتابعون والصالحين', 'الصحابه والتابعون والصالحين',
      'قصص الصحابة', 'الصحابة والصالحين', 'الصحابه والصالحين',
      'سير الصحابة', 'stories of the companions',
    ],
    builder: (_) => const StoriesScreen(initialCategoryId: 'companions'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'القصص القرآني الشريف', 'القصص القراني', 'القصص القرآني',
      'قصص القرآن الكريم', 'قصص القران', 'قصص القرآن',
      'quranic stories',
    ],
    builder: (_) => const StoriesScreen(initialCategoryId: 'quranic'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'متابعة قراءة القصة', 'استئناف قراءة القصة', 'اخر قصة قرأتها',
      'آخر قصة قرأتها',
    ],
    builder: (_) => const StoriesScreen(resumeLast: true),
  ),
  VoiceCommand(
    keywords: const <String>[
      'قصص وعبر القرآن والسنة', 'قصص وعبر القران والسنة', 'قسم القصص',
      'القصص', 'stories', 'histoires', 'kisah', 'hikayeler', 'قصے',
    ],
    builder: (_) => const StoriesScreen(),
  ),
  // فروع قسم الحج والعمرة بالاسم قبل القسم العام وقبل سورة الحج.
  VoiceCommand(
    keywords: const <String>[
      'العمرة خطوة بخطوة', 'عمرة خطوة بخطوة', 'خطوات العمرة',
      'مناسك العمرة', 'umrah step by step', 'umrah steps',
    ],
    builder: (_) => const HajjUmrahScreen(initialSectionId: 'umrah'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'الحج خطوة بخطوة', 'حج خطوة بخطوة', 'خطوات الحج',
      'مناسك الحج', 'hajj step by step', 'hajj steps',
    ],
    builder: (_) => const HajjUmrahScreen(initialSectionId: 'hajj'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'عدادات المناسك', 'عداد الطواف', 'عداد السعي',
      'عداد رمي الجمرات', 'عداد الجمرات', 'ritual counters',
      'tawaf counter', 'sai counter',
    ],
    builder: (_) => const HajjUmrahScreen(initialSectionId: 'counters'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'تجهيزات الحج', 'تجهيزات العمرة', 'التجهيزات والارشادات',
      'التجهيزات والإرشادات', 'ارشادات الحج', 'إرشادات الحج',
      'hajj preparation', 'umrah preparation',
    ],
    builder: (_) =>
        const HajjUmrahScreen(initialSectionId: 'preparation'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'استئناف الحج والعمرة', 'اخر موضع في الحج',
      'آخر موضع في الحج', 'كمل الحج والعمرة',
    ],
    builder: (_) => const HajjUmrahScreen(resumeLast: true),
  ),
  VoiceCommand(
    keywords: const <String>[
      'دليل ومرافق الحج والعمرة', 'قسم الحج والعمرة',
      'الحج والعمرة', 'الحج', 'العمرة', 'hajj and umrah',
      'hajj', 'umrah', 'hadj et omra', 'haji dan umrah',
      'hac ve umre', 'حج اور عمرہ',
    ],
    builder: (_) => const HajjUmrahScreen(),
  ),
  // فروع قسم الأحاديث بالاسم قبل القسم العام.
  VoiceCommand(
    keywords: const <String>[
      'صحيح البخاري', 'البخاري', 'sahih al bukhari', 'bukhari',
    ],
    builder: (_) => const HadithScreen(initialBookId: 'bukhari'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'صحيح مسلم', 'مسلم', 'sahih muslim', 'muslim',
    ],
    builder: (_) => const HadithScreen(initialBookId: 'muslim'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'الاربعون النووية', 'الأربعون النووية', 'الاربعين النووية',
      'forty nawawi', 'nawawi',
    ],
    builder: (_) => const HadithScreen(initialBookId: 'nawawi40'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'متابعة قراءة الحديث', 'استئناف قراءة الحديث', 'اخر حديث قرأته',
      'آخر حديث قرأته',
    ],
    builder: (_) => const HadithScreen(resumeLast: true),
  ),
  VoiceCommand(
    keywords: const <String>[
      'الاحاديث', 'الأحاديث', 'الحديث النبوي الشريف', 'الحديث النبوي',
      'كتب الحديث', 'الحديث', 'hadith',
      'hadis', 'حدیث',
    ],
    builder: (_) => const HadithScreen(),
  ),
  VoiceCommand(
    keywords: const <String>[
      'المكتبة الإسلامية', 'المكتبة الاسلامية', 'المكتبة', 'الكتب الاسلامية',
      'الكتب', 'library', 'bibliothèque', 'perpustakaan',
      'kütüphane', 'لائبریری',
    ],
    builder: (_) => const LibraryScreen(),
  ),
  VoiceCommand(
    keywords: const <String>[
      'اذاعات القرآن الكريم', 'إذاعات القرآن الكريم', 'اذاعات القرآن',
      'إذاعات القرآن', 'الاذاعات', 'الإذاعات', 'اذاعات', 'إذاعات',
      'الاذاعة', 'الإذاعة', 'ازاعة', 'الازاعة', 'راديو القرآن', 'الراديو',
      'quran radio', 'radio coran', 'radio quran', 'kuran radyosu',
      'قرآن ریڈیو',
    ],
    builder: (_) => const QuranRadioScreen(),
  ),
  VoiceCommand(
    keywords: const <String>[
      'المفضلة', 'المفضل', 'favorites', 'favourites', 'favoris', 'favorit',
      'favoriler', 'پسندیدہ',
    ],
    builder: (_) => const FavoritesScreen(),
  ),
  VoiceCommand(
    keywords: const <String>[
      'شهر رمضان', 'رمضان', 'ramadan', 'ramadhan', 'ramazan', 'رمضان المبارک',
    ],
    builder: (_) => const RamadanScreen(),
  ),
  VoiceCommand(
    keywords: const <String>[
      'اسماء الله الحسنى', 'أسماء الله الحسنى', 'الاسماء الحسنى',
      'الأسماء الحسنى', 'اسماء الله',
      'names of allah', 'noms d\'allah', 'asmaul husna',
      'allah\'ın isimleri', 'اللہ کے نام',
    ],
    builder: (_) => const AllahNamesScreen(),
  ),
  // صفحة «المزيد» وفروعها: المكتبة والقصص والحج ورمضان والتقويم
  // وأسماء الله والإعدادات أوامرها موجودة أصلًا في القائمة دي.
  VoiceCommand(
    keywords: const <String>[
      'صفحة المزيد', 'صفحه المزيد', 'قسم المزيد', 'المزيد',
      'more page', 'more', 'plus', 'lainnya', 'daha fazla', 'مزید',
    ],
    builder: (_) => const MoreScreen(),
  ),
  VoiceCommand(
    keywords: const <String>[
      'الملف الشخصي', 'حسابي', 'profile', 'mon profil', 'profil saya',
      'profilim', 'پروفائل',
    ],
    builder: (_) => const ProfileScreen(),
  ),
  VoiceCommand(
    keywords: const <String>[
      'حول التطبيق', 'عن التطبيق', 'about the app',
    ],
    builder: (_) => const AboutScreen(),
  ),
  VoiceCommand(
    keywords: const <String>[
      'الاعدادات العامة', 'الإعدادات العامة', 'الاعدادات', 'الإعدادات',
      'الضبط', 'settings', 'paramètres',
      'pengaturan', 'ayarlar', 'ترتیبات',
    ],
    builder: (_) => const SettingsScreen(),
  ),
];

/// تطبيع النص قبل المقارنة: تشكيل وهمزات وتاء مربوطة وعلامات ترقيم.
String _normalize(String text) {
  String t = text.toLowerCase();
  t = t.replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '');
  t = t
      .replaceAll('إ', 'ا')
      .replaceAll('أ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي')
      // الذال بتتنطق زاي في اللهجة المصرية: «إذاعة» تتسمع «ازاعة»
      // و«أذكار» تتسمع «ازكار»، فالتطبيع يوحّدهم على الزاي.
      .replaceAll('ذ', 'ز');
  t = t.replaceAll(RegExp(r'[^\w\s\u0600-\u06FF]'), ' ');
  return t.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// أسماء السور الـ114 بالعربية والإنجليزية ومرادفاتها المشهورة،
/// بنفس ترتيب المصحف، لأمر «افتح سورة البقرة» و«افتح البقرة».
const List<List<String>> _surahNames = <List<String>>[
  <String>['الفاتحة', 'ام الكتاب', 'al faatiha', 'faatiha'], // 1
  <String>['البقرة', 'al baqara', 'baqara'], // 2
  <String>['آل عمران', 'ال عمران', 'aal i imraan', 'i imraan'], // 3
  <String>['النساء', 'an nisaa', 'nisaa'], // 4
  <String>['المائدة', 'al maaida', 'maaida'], // 5
  <String>['الأنعام', 'al anaam', 'anaam'], // 6
  <String>['الأعراف', 'al araaf', 'araaf'], // 7
  <String>['الأنفال', 'al anfaal', 'anfaal'], // 8
  <String>['التوبة', 'at tawba', 'tawba'], // 9
  <String>['يونس', 'yunus'], // 10
  <String>['هود', 'hud'], // 11
  <String>['يوسف', 'yusuf'], // 12
  <String>['الرعد', 'ar rad', 'rad'], // 13
  <String>['إبراهيم', 'ibrahim'], // 14
  <String>['الحجر', 'al hijr', 'hijr'], // 15
  <String>['النحل', 'an nahl', 'nahl'], // 16
  <String>['الإسراء', 'al israa', 'israa'], // 17
  <String>['الكهف', 'al kahf', 'kahf'], // 18
  <String>['مريم', 'maryam'], // 19
  <String>['طه', 'طاها', 'taa haa'], // 20
  <String>['الأنبياء', 'al anbiyaa', 'anbiyaa'], // 21
  <String>['الحج', 'al hajj', 'hajj'], // 22
  <String>['المؤمنون', 'al muminoon', 'muminoon'], // 23
  <String>['النور', 'an noor', 'noor'], // 24
  <String>['الفرقان', 'al furqaan', 'furqaan'], // 25
  <String>['الشعراء', 'ash shuaraa', 'shuaraa'], // 26
  <String>['النمل', 'an naml', 'naml'], // 27
  <String>['القصص', 'al qasas', 'qasas'], // 28
  <String>['العنكبوت', 'al ankaboot', 'ankaboot'], // 29
  <String>['الروم', 'ar room', 'room'], // 30
  <String>['لقمان', 'luqman'], // 31
  <String>['السجدة', 'as sajda', 'sajda'], // 32
  <String>['الأحزاب', 'al ahzaab', 'ahzaab'], // 33
  <String>['سبأ', 'saba'], // 34
  <String>['فاطر', 'faatir'], // 35
  <String>['يس', 'ياسين', 'yaseen'], // 36
  <String>['الصافات', 'as saaffaat', 'saaffaat'], // 37
  <String>['ص', 'صاد', 'saad'], // 38
  <String>['الزمر', 'az zumar', 'zumar'], // 39
  <String>['غافر', 'ghafir'], // 40
  <String>['فصلت', 'fussilat'], // 41
  <String>['الشورى', 'ash shura', 'shura'], // 42
  <String>['الزخرف', 'az zukhruf', 'zukhruf'], // 43
  <String>['الدخان', 'ad dukhaan', 'dukhaan'], // 44
  <String>['الجاثية', 'al jaathiya', 'jaathiya'], // 45
  <String>['الأحقاف', 'al ahqaf', 'ahqaf'], // 46
  <String>['محمد', 'muhammad'], // 47
  <String>['الفتح', 'al fath', 'fath'], // 48
  <String>['الحجرات', 'al hujuraat', 'hujuraat'], // 49
  <String>['ق', 'قاف', 'qaaf'], // 50
  <String>['الذاريات', 'adh dhaariyat'], // 51
  <String>['الطور', 'at tur', 'tur'], // 52
  <String>['النجم', 'an najm', 'najm'], // 53
  <String>['القمر', 'al qamar', 'qamar'], // 54
  <String>['الرحمن', 'ar rahmaan', 'rahmaan'], // 55
  <String>['الواقعة', 'al waaqia', 'waaqia'], // 56
  <String>['الحديد', 'al hadid', 'hadid'], // 57
  <String>['المجادلة', 'al mujaadila', 'mujaadila'], // 58
  <String>['الحشر', 'al hashr', 'hashr'], // 59
  <String>['الممتحنة', 'al mumtahana', 'mumtahana'], // 60
  <String>['الصف', 'as saff', 'saff'], // 61
  <String>['الجمعة', 'al jumua', 'jumua'], // 62
  <String>['المنافقون', 'al munaafiqoon', 'munaafiqoon'], // 63
  <String>['التغابن', 'at taghaabun', 'taghaabun'], // 64
  <String>['الطلاق', 'at talaaq', 'talaaq'], // 65
  <String>['التحريم', 'at tahrim', 'tahrim'], // 66
  <String>['الملك', 'al mulk', 'mulk'], // 67
  <String>['القلم', 'al qalam', 'qalam'], // 68
  <String>['الحاقة', 'al haaqqa', 'haaqqa'], // 69
  <String>['المعارج', 'al maaarij', 'maaarij'], // 70
  <String>['نوح', 'nooh'], // 71
  <String>['الجن', 'al jinn', 'jinn'], // 72
  <String>['المزمل', 'al muzzammil', 'muzzammil'], // 73
  <String>['المدثر', 'al muddaththir', 'muddaththir'], // 74
  <String>['القيامة', 'al qiyaama', 'qiyaama'], // 75
  <String>['الإنسان', 'al insaan', 'insaan'], // 76
  <String>['المرسلات', 'al mursalaat', 'mursalaat'], // 77
  <String>['النبأ', 'an naba', 'naba'], // 78
  <String>['النازعات', 'an naaziaat', 'naaziaat'], // 79
  <String>['عبس', 'abasa'], // 80
  <String>['التكوير', 'at takwir', 'takwir'], // 81
  <String>['الانفطار', 'al infitaar', 'infitaar'], // 82
  <String>['المطففين', 'al mutaffifin', 'mutaffifin'], // 83
  <String>['الانشقاق', 'al inshiqaaq', 'inshiqaaq'], // 84
  <String>['البروج', 'al burooj', 'burooj'], // 85
  <String>['الطارق', 'at taariq', 'taariq'], // 86
  <String>['الأعلى', 'al alaa', 'alaa'], // 87
  <String>['الغاشية', 'al ghaashiya', 'ghaashiya'], // 88
  <String>['الفجر', 'al fajr', 'fajr'], // 89
  <String>['البلد', 'al balad', 'balad'], // 90
  <String>['الشمس', 'ash shams', 'shams'], // 91
  <String>['الليل', 'al lail', 'lail'], // 92
  <String>['الضحى', 'ad dhuhaa', 'dhuhaa'], // 93
  <String>['الشرح', 'الانشراح', 'ash sharh', 'sharh'], // 94
  <String>['التين', 'at tin', 'tin'], // 95
  <String>['العلق', 'al alaq', 'alaq'], // 96
  <String>['القدر', 'al qadr', 'qadr'], // 97
  <String>['البينة', 'al bayyina', 'bayyina'], // 98
  <String>['الزلزلة', 'az zalzala', 'zalzala'], // 99
  <String>['العاديات', 'al aadiyaat', 'aadiyaat'], // 100
  <String>['القارعة', 'al qaaria', 'qaaria'], // 101
  <String>['التكاثر', 'at takaathur', 'takaathur'], // 102
  <String>['العصر', 'al asr', 'asr'], // 103
  <String>['الهمزة', 'al humaza', 'humaza'], // 104
  <String>['الفيل', 'al fil', 'fil'], // 105
  <String>['قريش', 'quraish'], // 106
  <String>['الماعون', 'al maaun', 'maaun'], // 107
  <String>['الكوثر', 'al kawthar', 'kawthar'], // 108
  <String>['الكافرون', 'al kaafiroon', 'kaafiroon'], // 109
  <String>['النصر', 'an nasr', 'nasr'], // 110
  <String>['المسد', 'تبت', 'ابي لهب', 'al masad', 'masad'], // 111
  <String>['الإخلاص', 'al ikhlaas', 'ikhlaas'], // 112
  <String>['الفلق', 'al falaq', 'falaq'], // 113
  <String>['الناس', 'an naas', 'naas'], // 114
];

/// نتيجة مطابقة أمر صوتي: إما شاشة تُفتح، أو فعل داخل شاشة مفتوحة
/// أصلًا (قارئ مصحف أو كتاب) ينفذ في مكانه من غير نسخة تانية.
class _VoiceMatch {
  const _VoiceMatch({
    this.widget,
    this.action,
    this.scope,
    this.goHome = false,
    this.stopsListening = false,
    this.shareApp = false,
  });

  /// الأمر بيشغّل صوتيات (قرآن أو إذاعة): المايك يلغي نفسه ويوقف
  /// الاستماع المستمر بعد تنفيذه، عشان ما يكتبش اللي الشيخ بيقراه.
  final bool stopsListening;

  final Widget? widget;

  /// الرجوع للصفحة الرئيسية من أي شاشة.
  final bool goHome;

  /// مشاركة التطبيق من قائمة المشاركة الأصلية.
  final bool shareApp;

  /// فعل فرعي مثل tools/appearance/surah:2.
  final String? action;

  /// quran أو library: أين ينفذ الفعل إن كانت الشاشة مفتوحة.
  final String? scope;
}

/// أوامر الفروع جوه الأقسام: أطول كلمة مفتاحية تكسب، فـ«أدوات
/// المصحف» تروح للأدوات مش للفهرس، و«المظاهر» لمظاهر قارئ الكتاب.
class _BranchCommand {
  const _BranchCommand(this.keywords, this.action, this.scope);

  final List<String> keywords;
  final String action;
  final String scope;
}

const List<_BranchCommand> _branchCommands = <_BranchCommand>[
  _BranchCommand(
    <String>[
      'ادوات المصحف', 'أدوات المصحف', 'خيارات القراءه', 'خيارات القراءة',
      'ادوات القراءه', 'mushaf tools', 'reading options',
    ],
    'tools',
    'quran',
  ),
  _BranchCommand(
    <String>[
      'الصوتيات', 'صوتيات المصحف', 'التلاوات', 'تلاوات القران',
      'تلاوات القرآن', 'قائمه القراء', 'قائمة القراء',
      'القراء المعتمدين', 'reciters', 'quran audio',
    ],
    'audio',
    'quran',
  ),
  _BranchCommand(
    <String>['التفسير', 'تفسير القران', 'tafsir', 'exegesis'],
    'tafsir',
    'quran',
  ),
  _BranchCommand(
    <String>[
      'ترجمه القران', 'ترجمة القرآن', 'الترجمه', 'الترجمة',
      'quran translation', 'translation',
    ],
    'translation',
    'quran',
  ),
  _BranchCommand(
    <String>[
      'البحث في القران', 'ابحث في المصحف', 'بحث في المصحف',
      'البحث في المصحف', 'search the quran', 'quran search',
    ],
    'search',
    'quran',
  ),
  _BranchCommand(
    <String>[
      'المظاهر', 'مظاهر القراءه', 'مظاهر القراءة', 'مظهر القراءه',
      'reading appearance', 'appearances', 'appearance',
    ],
    'appearance',
    'library',
  ),
  _BranchCommand(
    <String>[
      'فصول الكتاب', 'قائمه الفصول', 'قائمة الفصول', 'الفصول',
      'book chapters', 'chapters',
    ],
    'chapters',
    'library',
  ),
  _BranchCommand(
    <String>['حجم الخط', 'تكبير الخط', 'تصغير الخط', 'font size'],
    'font',
    'library',
  ),
  _BranchCommand(
    <String>[
      'وقف التمرير', 'ايقاف التمرير', 'إيقاف التمرير', 'stop auto scroll',
    ],
    'autoscroll_stop',
    'library',
  ),
  _BranchCommand(
    <String>[
      'التمرير التلقائي', 'شغل التمرير', 'تشغيل التمرير', 'auto scroll',
    ],
    'autoscroll',
    'library',
  ),
];

/// فروع تفتح شاشتها على فرع بعينه: رمضان والإعدادات.
final List<VoiceCommand> _branchScreens = <VoiceCommand>[
  VoiceCommand(
    keywords: const <String>[
      'مدفع الافطار', 'مدفع الإفطار', 'مدفع رمضان', 'المدفع',
      'iftar cannon', 'ramadan cannon',
    ],
    builder: (_) => const RamadanScreen(openSection: 'cannon'),
  ),
  VoiceCommand(
    keywords: const <String>['المسحراتي', 'mesaharaty', 'musaharati'],
    builder: (_) => const RamadanScreen(openSection: 'mesaharaty'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'الامساكيه', 'الإمساكية', 'امساكيه رمضان', 'imsakiya', 'imsakiyya',
    ],
    builder: (_) => const RamadanScreen(),
  ),
  VoiceCommand(
    keywords: const <String>[
      'اذاعات عامه', 'إذاعات عامة', 'general radio stations',
    ],
    builder: (_) => const QuranRadioScreen(openFilter: 'general'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'مشاهير القراء', 'famous reciters radio',
    ],
    builder: (_) => const QuranRadioScreen(openFilter: 'reciters'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'رقيه وادعيه', 'رقية وأدعية', 'ruqyah radio',
    ],
    builder: (_) => const QuranRadioScreen(openFilter: 'ruqyah'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'اذاعاتي المفضله', 'إذاعاتي المفضلة', 'favorite radio stations',
    ],
    builder: (_) => const QuranRadioScreen(openFilter: 'favorites'),
  ),
  VoiceCommand(
    keywords: const <String>[
      'المكان وطريقه حساب الصلاه', 'المكان وطريقة حساب الصلاة',
      'طريقه حساب الصلاه', 'طريقة حساب الصلاة', 'اعدادات الاذان',
      'إعدادات الأذان', 'calculation method', 'adhan settings',
    ],
    builder: (_) => const SettingsScreen(openSection: 1),
  ),
  VoiceCommand(
    keywords: const <String>[
      'سمات البرنامج', 'سمات التطبيق', 'app themes', 'themes',
    ],
    builder: (_) => const SettingsScreen(openSection: 2),
  ),
  VoiceCommand(
    keywords: const <String>[
      'يوم الجمعه والصلاه على النبي', 'يوم الجمعة والصلاة على النبي',
      'الصلاه على النبي', 'الصلاة على النبي', 'سوره الكهف يوم الجمعه',
      'friday salawat',
    ],
    builder: (_) => const SettingsScreen(openSection: 3),
  ),
  VoiceCommand(
    keywords: const <String>[
      'الاشعار الدائم', 'الإشعار الدائم', 'الودجت', 'widget',
      'persistent notification',
    ],
    builder: (_) => const SettingsScreen(openSection: 4),
  ),
  VoiceCommand(
    keywords: const <String>[
      'الشروق والضحى وقيام الليل', 'قيام الليل', 'صلاه الضحى',
      'صلاة الضحى', 'تنبيه الشروق', 'qiyam', 'duha',
    ],
    builder: (_) => const SettingsScreen(openSection: 5),
  ),
  VoiceCommand(
    keywords: const <String>[
      'اعدادات الاذكار', 'إعدادات الأذكار', 'الاذكار العائمه',
      'الأذكار العائمة', 'adhkar settings', 'floating adhkar',
    ],
    builder: (_) => const SettingsScreen(openSection: 6),
  ),
  VoiceCommand(
    keywords: const <String>['حول البرنامج', 'about the app', 'about'],
    builder: (_) => const SettingsScreen(openSection: 7),
  ),
  VoiceCommand(
    keywords: const <String>[
      'فهرس القران', 'فهرس القرآن', 'فهرس السور', 'فهرس المصحف',
      'quran index', 'surah index',
    ],
    builder: (_) => const QuranReaderScreen(),
  ),
];

/// أسماء مختصرة مشهورة للإذاعات يقولها المستخدم بالصوت.
const Map<String, List<String>> _stationAliases = <String, List<String>>{
  'إذاعة القرآن الكريم القاهرة': <String>['القاهره', 'القاهرة', 'cairo'],
  'إذاعة القرآن الكريم مكة المكرمة': <String>['مكه', 'مكة', 'الحرم المكي', 'makkah'],
  'عبد الباسط عبد الصمد': <String>['عبد الباسط', 'abdul basit'],
  'محمد صديق المنشاوي': <String>['المنشاوي', 'minshawi'],
  'محمود خليل الحصري': <String>['الحصري', 'hussary'],
  'مشاري راشد العفاسي': <String>['العفاسي', 'alafasy'],
  'ماهر المعيقلي': <String>['المعيقلي', 'muaiqly'],
  'عبد الرحمن السديس': <String>['السديس', 'sudais'],
  'سعد الغامدي': <String>['الغامدي', 'ghamdi'],
  'ياسر الدوسري': <String>['الدوسري', 'dosari'],
  'ناصر القطامي': <String>['القطامي', 'qatami'],
  'سعود الشريم': <String>['الشريم', 'shuraim'],
  'أبو بكر الشاطري': <String>['الشاطري', 'shatri'],
  'تفسير القرآن الكريم': <String>['اذاعه التفسير', 'إذاعة التفسير'],
  'الفتاوى العامة والشرعية': <String>['الفتاوى', 'fatwa'],
  'إذاعة سورة البقرة': <String>['اذاعه البقره'],
  'إذاعة الرقية الشرعية': <String>['الرقيه', 'الرقية', 'ruqyah'],
  'أذكار اليوم والليلة': <String>['اذكار اليوم', 'أذكار اليوم'],
};

/// مطابقة سورة بالاسم: «سورة البقرة» أو «البقرة» بعد فعل الفتح،
/// حتى لا تلتقط أسماء قصيرة مثل النور والحج من كلام آخر.
int? _matchSurah(String text) {
  String rest = text;
  for (final String verb in const <String>[
    'افتح لي', 'افتح', 'شغل', 'اقرا', 'اقرأ', 'روح ل', 'روح', 'هات',
    'open', 'read', 'play', 'go to',
  ]) {
    final String v = _normalize(verb);
    if (rest == v) return null;
    if (rest.startsWith('$v ')) {
      rest = rest.substring(v.length + 1);
      break;
    }
  }
  int? best;
  int bestLength = 0;
  for (int i = 0; i < _surahNames.length; i++) {
    for (final String name in _surahNames[i]) {
      final String n = _normalize(name);
      if (n.isEmpty) continue;
      final bool hit = rest == n ||
          rest == 'سوره $n' ||
          rest == 'سورة $n' ||
          rest == 'surah $n' ||
          rest == 'sura $n' ||
          text.contains('سوره $n') ||
          text.contains('surah $n');
      if (hit && n.length > bestLength) {
        best = i + 1;
        bestLength = n.length;
      }
    }
  }
  return best;
}

/// مطابقة الكلام المسموع بأمر: كتاب بالاسم، سورة بالاسم، فرع جوه
/// قسم، ثم أطول كلمة مفتاحية بين الأقسام وفروع الشاشات.
_VoiceMatch? _matchCommand(String spoken, AppStrings strings) {
  final String text = _normalize(spoken);
  if (text.isEmpty) return null;
  // الرجوع للرئيسية قبل كل شيء: «افتح الصفحة الرئيسية» و«الرئيسية».
  const List<String> homePhrases = <String>[
    'الصفحه الرئيسيه', 'الصفحة الرئيسية', 'الرئيسيه', 'الرئيسية',
    'ارجع للرئيسيه', 'ارجع للرئيسية', 'روح للرئيسيه', 'روح للرئيسية',
    'home page', 'go home', 'home', "page d'accueil", 'accueil',
    'halaman utama', 'beranda', 'ana sayfa', 'ana ekrana',
    'مرکزی صفحہ', 'ہوم',
  ];
  for (final String phrase in homePhrases) {
    if (text.contains(_normalize(phrase))) {
      return const _VoiceMatch(goHome: true);
    }
  }
  // مشاركة التطبيق فعل مش شاشة: «شارك التطبيق» تفتح قائمة
  // المشاركة الأصلية على طول.
  for (final String phrase in const <String>[
    'مشاركة التطبيق', 'مشاركه التطبيق', 'شارك التطبيق',
    'share the app', 'share app',
  ]) {
    if (text.contains(_normalize(phrase))) {
      return const _VoiceMatch(shareApp: true);
    }
  }
  for (final String title in libraryBookTitles) {
    if (text.contains(_normalize(title))) {
      return _VoiceMatch(widget: LibraryScreen(openBookTitle: title));
    }
  }
  // كلمة الإذاعة بأي صورة تتسمع بيها: إذاعة/ازاعة/إذاعات/ازاعات/
  // راديو. دي نية إذاعة صريحة تكسب كلمة «القرآن» اللي فيها، فـ«شغل
  // إذاعة القرآن الكريم» تفتح إذاعات القرآن الكريم مش المصحف،
  // و«إذاعة» لوحدها زي البحث: تكمل من عندها وتفتح القسم.
  final bool radioWord = text.contains('ازاعه') ||
      text.contains('ازاعات') ||
      text.contains('راديو') ||
      text.contains('radio');
  final bool radioBranch = text.contains('ازاعات عامه') ||
      text.contains('ازاعاتي') ||
      text.contains('مشاهير القراء') ||
      text.contains('رقيه وادعيه');
  // المرتل والمجود: «شغلي المجود» و«ارجع مرتل» يبدّلوا تبويب
  // الصوتيات ويشغّلوا، ولو معاهم اسم قارئ يتشغّل القارئ بالنمط ده.
  String? audioStyle;
  if (text.contains('مجود') ||
      text.contains('تجويد') ||
      text.contains('mujawwad') ||
      text.contains('mujawad')) {
    audioStyle = 'mujawwad';
  } else if (text.contains('مرتل') ||
      text.contains('ترتيل') ||
      text.contains('murattal') ||
      text.contains('muratal')) {
    audioStyle = 'murattal';
  }
  // إذاعة بالاسم قبل السور: «إذاعة سورة البقرة» إذاعة مش سورة.
  if (radioWord || text.contains('شغل')) {
    String? bestStation;
    int bestStationLength = 0;
    for (final String name in radioStationNames) {
      for (final String alias in <String>[
        name,
        name.replaceAll('إذاعة ', ''),
        ...(_stationAliases[name] ?? const <String>[]),
      ]) {
        final String a = _normalize(alias);
        if (a.isNotEmpty &&
            text.contains(a) &&
            a.length > bestStationLength) {
          bestStation = name;
          bestStationLength = a.length;
        }
      }
    }
    if (bestStation != null) {
      // السياق الحالي يتحكم: جوه قسم الإذاعات «شغل عبد الباسط
      // عبد الصمد» يتشغّل في الإذاعة في مكانه، حتى لو المصحف
      // مفتوح تحتها في الخلفية.
      if (quranRadioVoiceAction.value != null) {
        return _VoiceMatch(
          action: 'station:$bestStation',
          scope: 'radio',
          stopsListening: true,
        );
      }
      // جوه المصحف أو صوتياته ومن غير كلمة إذاعة: «شغل القارئ
      // الفلاني» يتشغل في صوتيات المصحف على السورة الحالية.
      final bool reciterStation =
          !bestStation.startsWith('إذاعة') &&
          bestStation != 'تفسير القرآن الكريم' &&
          bestStation != 'الفتاوى العامة والشرعية' &&
          bestStation != 'أذكار اليوم والليلة';
      if (!radioWord &&
          reciterStation &&
          quranReaderVoiceAction.value != null) {
        return _VoiceMatch(
          action: audioStyle == null
              ? 'reciter:$bestStation'
              : 'reciter:$bestStation|$audioStyle',
          scope: 'quran',
          stopsListening: true,
        );
      }
      return _VoiceMatch(
        widget: QuranRadioScreen(openStationName: bestStation),
        stopsListening: true,
      );
    }
  }
  // إذاعة من غير اسم محطة: «إذاعة» و«الإذاعة» و«ازاعة» و«شغل
  // إذاعة القرآن الكريم» تفتح قسم إذاعات القرآن الكريم نفسه.
  // فروع «اذاعات عامة» و«اذاعاتي المفضلة» تفضل لمطابقتها تحت،
  // ولو القسم مفتوح أصلًا ما نفتحش نسخة تانية فوقه.
  if (radioWord && !radioBranch && audioStyle == null) {
    if (quranRadioVoiceAction.value != null) {
      return const _VoiceMatch(action: 'open', scope: 'radio');
    }
    return const _VoiceMatch(widget: QuranRadioScreen());
  }
  if (audioStyle != null) {
    return _VoiceMatch(
      action: 'style:$audioStyle',
      scope: 'quran',
      stopsListening: true,
    );
  }
  // اسم من أسماء الله الحسنى باسمه، بسياق واضح زي «معنى الرحمن»
  // و«اسم الله الرحيم» و«الدعاء باسم الغفور»، قبل مطابقة السور عشان
  // «الرحمن» هنا اسم مش سورة، وأطول اسم يكسب.
  final bool allahNameContext = text.contains('اسم الله') ||
      text.contains('اسماء الله') ||
      text.contains('الاسماء الحسني') ||
      text.contains('معني') ||
      text.contains('الدعاء باسم') ||
      text.contains('ادعي باسم') ||
      text.contains('افتح اسم');
  if (allahNameContext) {
    AllahName? bestName;
    int bestNameLength = 0;
    for (final AllahName name in allahNames) {
      final String n = _normalize(name.name);
      if (n.isNotEmpty &&
          text.contains(n) &&
          n.length > bestNameLength) {
        bestName = name;
        bestNameLength = n.length;
      }
    }
    if (bestName != null) {
      return _VoiceMatch(
        widget: AllahNamesScreen(initialNameNumber: bestName.number),
      );
    }
  }
  // «افتح القصص» قسم القصص، و«سورة القصص» وحدها للمصحف.
  // و«افتح الحج» قسم الحج والعمرة، و«سورة الحج» وحدها للمصحف.
  final bool storiesWord = text.contains('القصص') &&
      !text.contains('سوره القصص') &&
      !text.contains('سورة القصص');
  final bool hajjWord = (text.contains('الحج') ||
          text.contains('العمره') ||
          text.contains('العمرة')) &&
      !text.contains('سوره الحج') &&
      !text.contains('سورة الحج');
  final int? surah =
      (storiesWord || hajjWord) ? null : _matchSurah(text);
  if (surah != null) {
    return _VoiceMatch(action: 'surah:$surah', scope: 'quran');
  }
  _BranchCommand? bestBranch;
  int bestBranchLength = 0;
  for (final _BranchCommand branch in _branchCommands) {
    for (final String keyword in branch.keywords) {
      final String k = _normalize(keyword);
      if (k.isNotEmpty && text.contains(k) && k.length > bestBranchLength) {
        bestBranch = branch;
        bestBranchLength = k.length;
      }
    }
  }
  VoiceCommand? best;
  int bestLength = 0;
  for (final VoiceCommand command in <VoiceCommand>[
    ..._branchScreens,
    ..._commands,
  ]) {
    for (final String keyword in command.keywords) {
      final String k = _normalize(keyword);
      if (k.isNotEmpty && text.contains(k) && k.length > bestLength) {
        best = command;
        bestLength = k.length;
      }
    }
  }
  if (bestBranch != null && bestBranchLength >= bestLength) {
    return _VoiceMatch(action: bestBranch.action, scope: bestBranch.scope);
  }
  if (best == null) return null;
  return _VoiceMatch(widget: best.builder(strings));
}

/// هل الأمر «افتح آخر كتاب قرأته» بأي لغة مدعومة؟
bool _isLastBookCommand(String spoken) {
  final String text = _normalize(spoken);
  const List<String> phrases = <String>[
    'اخر كتاب', 'آخر كتاب', 'الكتاب اللي كنت بقراه', 'الكتاب اللي بقراه',
    'متابعه قراءه الكتاب', 'متابعة قراءة الكتاب', 'كمل قراءه',
    'last book', 'continue reading', 'dernier livre',
    'buku terakhir', 'son kitap', 'آخری کتاب',
  ];
  for (final String phrase in phrases) {
    if (text.contains(_normalize(phrase))) return true;
  }
  return false;
}

/// هل مستطيل الاستماع مفتوح الآن؟ تخفي أيقونة المايك نفسها أثناءه.
final ValueNotifier<bool> _voiceSheetOpen = ValueNotifier<bool>(false);

/// أيقونة المايك العائمة الموجودة في كل الأقسام.
/// قابلة للمسك والتحريك بالإيد لأي مكان فاضي حتى لا تداري أجزاء
/// مهمة، وموضعها محفوظ. الدوسة العادية تفتح الاستماع والسحب يحركها.
/// الموضع الافتراضي: العربية يمين والإنجليزية يسار.
class VoiceMicButton extends StatefulWidget {
  const VoiceMicButton({super.key, required this.navigatorKey});

  final GlobalKey<NavigatorState> navigatorKey;

  @override
  State<VoiceMicButton> createState() => _VoiceMicButtonState();
}

class _VoiceMicButtonState extends State<VoiceMicButton> {
  static const double _size = 56;
  static const String _xKey = 'voice_mic_x_fraction';
  static const String _yKey = 'voice_mic_y_fraction';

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
    return ValueListenableBuilder<bool>(
      valueListenable: _voiceSheetOpen,
      builder: (BuildContext context, bool open, Widget? child) {
        if (open) return const SizedBox.shrink();
        final BuildContext? navContext = widget.navigatorKey.currentContext;
        final bool isArabic =
            navContext == null || AppStrings.of(navContext).isArabic;
        final Size screen = MediaQuery.sizeOf(context);
        final EdgeInsets padding = MediaQuery.paddingOf(context);
        final Offset fraction = _fraction ??
            Offset(
              isArabic
                  ? (screen.width - 16 - _size) / screen.width
                  : 16 / screen.width,
              (screen.height - 96 - _size) / screen.height,
            );
        final double maxLeft = screen.width - _size - 8;
        final double maxTop = screen.height - padding.bottom - _size - 8;
        final double left =
            (fraction.dx * screen.width).clamp(8.0, maxLeft).toDouble();
        final double top = (fraction.dy * screen.height)
            .clamp(padding.top + 8, maxTop)
            .toDouble();
        // زر مخصص بدون Tooltip: الأيقونة مركبة فوق Navigator خارج
        // Overlay، وTooltip يحتاج Overlay فيرمي خطأ يظهر كشاشة حمراء.
        // اللون وردي مميز غير مستخدم في أقسام التطبيق.
        return Positioned(
          left: left,
          top: top,
          child: Semantics(
            button: true,
            label: isArabic
                ? 'الأوامر الصوتية، اسحب لتحريك الزر'
                : 'Voice commands, drag to move the button',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // السحب يبدأ فور اللمس من غير انتظار مسافة التردد،
              // فيتحرك الزر مع الصباع مباشرة بسلاسة.
              dragStartBehavior: DragStartBehavior.down,
              onTap: () {
                final BuildContext? ctx = widget.navigatorKey.currentContext;
                if (ctx != null) unawaited(showVoiceCommands(ctx));
              },
              onPanUpdate: (DragUpdateDetails details) {
                // التراكم من الموضع الحالي المحفوظ في الحالة نفسها،
                // لا من left/top الملتقطين وقت البناء: أحداث سحب
                // كتير بتوصل قبل إعادة البناء، ولو كل حدث اتحسب من
                // الموضع القديم ضاعت أغلب حركة الصباع وبقى السحب بطيئًا.
                final Offset current = _fraction ?? fraction;
                setState(() {
                  _fraction = Offset(
                    ((current.dx * screen.width + details.delta.dx) /
                            screen.width)
                        .clamp(8 / screen.width, maxLeft / screen.width)
                        .toDouble(),
                    ((current.dy * screen.height + details.delta.dy) /
                            screen.height)
                        .clamp((padding.top + 8) / screen.height,
                            maxTop / screen.height)
                        .toDouble(),
                  );
                });
              },
              onPanEnd: (_) => unawaited(_savePosition()),
              child: Container(
                width: _size,
                height: _size,
                decoration: BoxDecoration(
                  color: const Color(0xFFD81B9A),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x55000000),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.mic_rounded,
                  size: 28,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// فتح الاستماع المستمر: دوسة واحدة على المايك، وبعد تنفيذ كل أمر
/// يرجع يسمع لوحده لطلب تاني، لحد ما المستخدم يدوس «إيقاف الاستماع»
/// أو يقفل المستطيل بنفسه.
Future<void> showVoiceCommands(BuildContext context) async {
  if (_voiceSheetOpen.value) return;
  _voiceSheetOpen.value = true;
  try {
    while (context.mounted) {
      final bool executed = await _showVoiceCommandsOnce(context);
      if (!executed || !context.mounted) break;
      // مهلة قصيرة لظهور الشاشة أو الفرع المطلوب، ثم نسمع من جديد
      // من غير ما المستخدم يدوس المايك تاني.
      await Future<void>.delayed(const Duration(milliseconds: 600));
    }
  } finally {
    _voiceSheetOpen.value = false;
  }
}

/// جولة استماع واحدة داخل الوضع المستمر: ترجع true لو اتنفذ أمر
/// ونكمل سماع، وfalse لو المستخدم وقّف الاستماع.
Future<bool> _showVoiceCommandsOnce(BuildContext context) async {
  try {
    final AppStrings strings = AppStrings.of(context);
    final _VoiceMatch? match = await showModalBottomSheet<_VoiceMatch>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) =>
          _VoiceSheet(strings: strings),
    );
    if (match == null || !context.mounted) return false;
    if (match.goHome) {
      Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
      return true;
    }
    if (match.shareApp) {
      unawaited(const AdhkarShareService().shareText(
        strings.isArabic
            ? 'رفيق الدرب — كل ما يحتاجه المسلم في تطبيق واحد. '
                'تطبيق مجاني خالص لوجه الله تعالى وخالٍ تمامًا من '
                'الإعلانات، نسألكم الدعاء بظهر الغيب.'
            : 'Rafiq Al Darb — everything a Muslim needs, in one app. '
                'Completely free for the sake of Allah, with no ads.',
      ));
      // قائمة المشاركة مفتوحة: نوقف الاستماع المستمر لحد ما يرجع.
      return false;
    }
    final Widget? target = match.widget;
    if (target != null) {
      unawaited(Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (BuildContext c) => target),
      ));
      // شغّلنا صوتيات: المايك يلغي نفسه وما يرجعش يسمع، عشان ما
      // يكتبش تلاوة الشيخ أو الإذاعة كأنها أوامر.
      return !match.stopsListening;
    }
    // فعل فرعي: ينفذ داخل الشاشة المفتوحة أصلًا إن وجدت، وإلا
    // نفتح شاشته على الفرع المطلوب (سورة، أدوات مصحف، مظاهر كتاب).
    final String action = match.action ?? '';
    if (match.scope == 'quran') {
      // صوتيات المصحف مفتوحة أصلًا: نبدّل التبويب ونشغّل فيها في
      // مكانها بدل فتح نسخة تانية فوقها.
      final void Function(String)? audioHandler =
          quranAudioVoiceAction.value;
      if (audioHandler != null &&
          (action.startsWith('style:') || action.startsWith('reciter:'))) {
        WidgetsBinding.instance
            .addPostFrameCallback((_) => audioHandler(action));
        return !match.stopsListening;
      }
      final void Function(String)? handler = quranReaderVoiceAction.value;
      if (handler != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => handler(action));
      } else if (action.startsWith('surah:')) {
        final int? number = int.tryParse(action.substring(6));
        unawaited(Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (BuildContext c) =>
                QuranReaderScreen(initialSurahNumber: number),
          ),
        ));
      } else {
        unawaited(Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (BuildContext c) =>
                QuranReaderScreen(initialTool: action),
          ),
        ));
      }
      return !match.stopsListening;
    }
    if (match.scope == 'radio') {
      // جوه قسم الإذاعات: المحطة تتشغّل في مكانها من غير نسخة
      // تانية، و«الإذاعة» وهو مفتوح أصلًا ما تعملش حاجة.
      final void Function(String)? handler = quranRadioVoiceAction.value;
      if (handler != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => handler(action));
        return !match.stopsListening;
      }
      unawaited(Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext c) => const QuranRadioScreen(),
        ),
      ));
      return !match.stopsListening;
    }
    if (match.scope == 'library') {
      final void Function(String)? handler = libraryReaderVoiceAction.value;
      if (handler != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => handler(action));
        return true;
      }
      final String? title = await libraryLastBookTitle();
      if (!context.mounted) return false;
      unawaited(Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext c) => LibraryScreen(
            openBookTitle: title,
            openReaderTool: title == null ? null : action,
          ),
        ),
      ));
    }
    return true;
  } catch (_) {
    return false;
  }
}

class _VoiceSheet extends StatefulWidget {
  const _VoiceSheet({required this.strings});

  final AppStrings strings;

  @override
  State<_VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<_VoiceSheet> {
  /// SpeechToText نسخة واحدة مشتركة في الحزمة، وردود الخطأ والحالة
  /// تتسجل مرة واحدة عند أول تهيئة. فبنوجّهها دايمًا لمستطيل
  /// الاستماع المفتوح حاليًا، وإلا وصلت ردود الجولة التانية لمستطيل
  /// الجولة الأولى اللي اتقفل وعلق الاستماع المستمر.
  static _VoiceSheetState? _active;

  final SpeechToText _speech = SpeechToText();

  /// رقم جولة الاستماع الحالية: نتائج أي جولة سابقة متأخرة تتجاهل
  /// عشان الأمر ما يتكررش وما يلخبطش الجولة الجديدة.
  int _generation = 0;

  /// آخر نشاط وصل من الميكروفون، للمراقب اللي يعيد الاستماع لوحده
  /// لو الجلسة وقفت من غير ما توصل نتيجة أو حالة.
  DateTime _lastActivity = DateTime.now();
  DateTime? _recoveringSince;
  Timer? _watchdog;
  String _heard = '';
  String _message = '';
  bool _listening = false;
  bool _finished = false;

  /// المستخدم دوس «إيقاف الاستماع»: نقفل الوضع المستمر كله.
  bool _stopped = false;

  /// بنعالج نتيجة أو بنعيد الاستماع بعدها، فنتجاهل أي نتيجة أو
  /// حالة متأخرة من الجولة اللي فاتت عشان ما تتكررش الأوامر.
  bool _busy = false;

  /// محاولات إعادة الاستماع التلقائية عند نتيجة فاضية أو خطأ مبكر،
  /// عشان المستطيل ما يقفلش على المستخدم قبل ما يلحق يتكلم.
  int _retries = 0;
  bool _recovering = false;
  bool _starting = false;

  /// مؤقت التنفيذ السريع من النتائج الجزئية: لو اتعرفنا على أمر
  /// وثبت الكلام لحظة قصيرة ننفذ على طول من غير انتظار انتهاء الاستماع.
  Timer? _partialTimer;

  /// مؤقت إعادة الاستماع لوحده بعد أمر مش مفهوم في الوضع المستمر.
  Timer? _restartTimer;

  bool get _ar => widget.strings.isArabic;

  @override
  void initState() {
    super.initState();
    _active = this;
    _message = _ar
        ? 'الاستماع المستمر شغال، استنى لحظة...'
        : 'Continuous listening is on, one moment...';
    // مراقب: لو المستطيل بيقول «اتكلم الآن» والميكروفون مش بيسمع
    // فعليًا، أو الجلسة علقت من غير أي نشاط، نعيد الاستماع لوحدنا
    // بدل ما يفضل معلق والمستخدم يتكلم على الفاضي.
    _watchdog = Timer.periodic(
      const Duration(milliseconds: 1500),
      (_) => _checkListeningAlive(),
    );
    unawaited(_start());
  }

  void _checkListeningAlive() {
    if (!mounted || _finished || _stopped || _busy || _starting) return;
    if (_recovering) {
      final DateTime? since = _recoveringSince;
      if (since != null &&
          DateTime.now().difference(since) > const Duration(seconds: 4)) {
        _recovering = false;
        _recoveringSince = null;
        unawaited(_start(retry: true));
      }
      return;
    }
    if (!_listening) return;
    final Duration sinceActivity = DateTime.now().difference(_lastActivity);
    final bool silentTooLong = sinceActivity > const Duration(seconds: 12);
    final bool notActuallyListening = !_speech.isListening &&
        sinceActivity > const Duration(milliseconds: 2500);
    if (notActuallyListening || silentTooLong) {
      _generation++;
      _listening = false;
      unawaited(_speech.cancel());
      _retryOrFail();
    }
  }

  @override
  void dispose() {
    _partialTimer?.cancel();
    _restartTimer?.cancel();
    _watchdog?.cancel();
    if (identical(_active, this)) _active = null;
    // لو خلصنا بأمر متنفذ، الجلسة اتقفلت واتستنى قفلها في _finish
    // قبل قفل المستطيل. إلغاء تاني هنا من غير انتظار ممكن يوصل
    // متأخر ويلغي جولة الاستماع اللي بعدها في الوضع المستمر.
    if (!_finished) unawaited(_speech.cancel());
    super.dispose();
  }

  /// إيقاف الوضع المستمر بزرار واضح أو علامة القفل: نقفل المستطيل
  /// من غير أمر، فالحلقة بره تقف والمايك يرجع لشكله العادي.
  void _stopContinuous() {
    if (_finished) return;
    _stopped = true;
    _finished = true;
    _partialTimer?.cancel();
    _restartTimer?.cancel();
    unawaited(_speech.cancel());
    Navigator.of(context).pop();
  }

  /// بعد أمر مش مفهوم نرجع نسمع لوحدنا بعد ما الرسالة تبان لحظة،
  /// من غير ما المستخدم يدوس حاجة، لحد ما يوقف هو بنفسه.
  void _scheduleRestart() {
    _partialTimer?.cancel();
    unawaited(_speech.stop());
    _restartTimer?.cancel();
    _restartTimer = Timer(const Duration(milliseconds: 1400), () {
      if (!mounted || _finished || _stopped) return;
      if (_starting) {
        _scheduleRestart();
        return;
      }
      _busy = false;
      unawaited(_start());
    });
  }

  /// لغة التعرف تتبع لغة التطبيق المختارة في شاشات التثبيت.
  Future<String?> _localeId() async {
    String lang = _ar ? 'ar' : 'en';
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? json = prefs.getString('adhan_settings_json');
      if (json != null) {
        final Object? decoded = jsonDecode(json);
        if (decoded is Map && decoded['onboardingLanguage'] is String) {
          lang = decoded['onboardingLanguage'] as String;
        }
      }
    } catch (_) {
      // لغة الواجهة الحالية تكفي عند تعذر القراءة.
    }
    const Map<String, String> preferred = <String, String>{
      'ar': 'ar_EG',
      'en': 'en_US',
      'fr': 'fr_FR',
      'id': 'id_ID',
      'tr': 'tr_TR',
      'ur': 'ur_PK',
    };
    try {
      final List<LocaleName> locales = await _speech.locales();
      final String? want = preferred[lang];
      for (final LocaleName locale in locales) {
        if (locale.localeId == want) return locale.localeId;
      }
      for (final LocaleName locale in locales) {
        if (locale.localeId.toLowerCase().startsWith(lang)) {
          return locale.localeId;
        }
      }
    } catch (_) {
      // لغة الهاتف الافتراضية عند تعذر جلب القائمة.
    }
    return preferred[lang];
  }

  Future<void> _start({bool retry = false}) async {
    if (_finished || _starting || _stopped) return;
    _starting = true;
    if (!retry) _retries = 0;
    // ما نقولش «اتكلم» غير لما الاستماع يبدأ فعليًا، عشان المستخدم
    // ما يتكلمش أثناء التهيئة ويضيع كلامه.
    setState(() {
      _heard = '';
      _listening = false;
      _message = _ar ? 'استنى لحظة...' : 'One moment...';
    });
    try {
      // جلسة الجولة اللي فاتت لازم تتقفل تمامًا قبل ما نبدأ جولة
      // جديدة، وإلا طلب الاستماع الجديد يترفض في صمت والمستطيل
      // يقول «اتكلم الآن» والميكروفون مش بيلقط.
      if (_speech.isListening) {
        try {
          await _speech.stop().timeout(const Duration(milliseconds: 800));
        } catch (_) {}
        try {
          await _speech.cancel().timeout(const Duration(milliseconds: 800));
        } catch (_) {}
        for (int i = 0; i < 20 && _speech.isListening; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
        await Future<void>.delayed(const Duration(milliseconds: 300));
        if (!mounted || _finished || _stopped) return;
      }
      final bool available = await _speech
          .initialize(
            onError: (SpeechRecognitionError e) => _active?._onError(e),
            onStatus: (String status) => _active?._onStatus(status),
          )
          .timeout(const Duration(seconds: 8), onTimeout: () => false);
      if (!mounted || _finished) return;
      if (!available) {
        setState(() {
          _listening = false;
          _message = _ar
              ? 'الميكروفون مش متاح أو الإذن مرفوض. فعّل إذن الميكروفون وحاول تاني.'
              : 'Microphone unavailable or permission denied. Enable it and try again.';
        });
        return;
      }
      final String? localeId = await _localeId()
          .timeout(const Duration(seconds: 3), onTimeout: () => null);
      if (!mounted || _finished || _stopped) return;
      _recovering = false;
      _recoveringSince = null;
      final int generation = ++_generation;
      _lastActivity = DateTime.now();
      setState(() {
        _listening = true;
        _message = _ar
            ? 'الاستماع المستمر شغال، اتكلم الآن...'
            : 'Continuous listening is on, speak now...';
      });
      await _speech
          .listen(
            onResult: (SpeechRecognitionResult result) {
              if (generation == _generation) _onResult(result);
            },
            listenOptions: SpeechListenOptions(
              localeId: localeId,
              listenFor: const Duration(seconds: 25),
              pauseFor: const Duration(seconds: 5),
              partialResults: true,
              cancelOnError: false,
            ),
          )
          .timeout(const Duration(seconds: 5), onTimeout: () {});
      _lastActivity = DateTime.now();
    } catch (_) {
      // أي فشل في بدء الاستماع نعيد المحاولة لوحدنا بدل التعليق
      // على رسالة «اتكلم الآن» من غير ميكروفون شغال.
      if (mounted && !_finished && !_stopped) {
        _listening = false;
        _retryOrFail();
      }
    } finally {
      _starting = false;
    }
  }

  /// نتيجة فاضية أو خطأ مبكر: نعيد الاستماع تلقائيًا مرتين قبل ما
  /// نظهر «حاول تاني»، عشان ما يقفلش قبل ما المستخدم يلحق يتكلم.
  void _retryOrFail() {
    if (!mounted || _finished || _stopped || _busy || _recovering) return;
    // الوضع المستمر ما بيقفش من نفسه: بعد المحاولات السريعة نرجع
    // نسمع من جديد لوحدنا، والإيقاف بيد المستخدم بس.
    _recovering = true;
    _recoveringSince = DateTime.now();
    final bool quickRetry = _retries < 2;
    if (quickRetry) _retries++;
    setState(() {
      _listening = false;
      _message = _ar
          ? 'الاستماع المستمر شغال، لسه سامعك، اتكلم...'
          : 'Continuous listening is on, still listening, speak...';
    });
    _delayedRestart(quickRetry ? 700 : 1200, quickRetry);
  }

  /// إعادة الاستماع بعد مهلة، ولو بدء الجولة اللي فاتت لسه شغال
  /// نستنى ونحاول تاني بدل ما تضيع إعادة الاستماع ويعلق المستطيل.
  void _delayedRestart(int milliseconds, bool quickRetry) {
    unawaited(Future<void>.delayed(
      Duration(milliseconds: milliseconds),
      () {
        if (!mounted || _finished || _stopped) return;
        if (_starting) {
          _delayedRestart(500, quickRetry);
          return;
        }
        unawaited(_start(retry: quickRetry));
      },
    ));
  }

  void _onResult(SpeechRecognitionResult result) {
    if (!mounted || _finished || _stopped || _busy) return;
    _lastActivity = DateTime.now();
    setState(() => _heard = result.recognizedWords);
    _partialTimer?.cancel();
    if (result.finalResult) {
      if (result.recognizedWords.trim().isEmpty) {
        _retryOrFail();
        return;
      }
      unawaited(_finish(result.recognizedWords));
      return;
    }
    // تنفيذ سريع: أول ما يتعرف على أمر من النتيجة الجزئية ويثبت
    // الكلام ٤٠٠ مللي ثانية من غير كلام جديد، ننفذ فورًا.
    final String heard = result.recognizedWords;
    if (_isLastBookCommand(heard) ||
        _matchCommand(heard, widget.strings) != null) {
      _partialTimer = Timer(const Duration(milliseconds: 400), () {
        if (mounted && !_finished && _heard == heard) {
          unawaited(_finish(heard));
        }
      });
    }
  }

  void _onStatus(String status) {
    if (!mounted || _finished || _stopped || _busy) return;
    _lastActivity = DateTime.now();
    if (status == 'done' || status == 'notListening') {
      if (_heard.trim().isNotEmpty) {
        unawaited(_finish(_heard));
      } else if (_listening) {
        // الاستماع قفل من غير كلام: نعيد المحاولة بدل القفل الفوري.
        _retryOrFail();
      }
    }
  }

  void _onError(SpeechRecognitionError error) {
    if (!mounted || _finished || _stopped || _busy) return;
    _lastActivity = DateTime.now();
    if (_heard.trim().isNotEmpty) {
      unawaited(_finish(_heard));
      return;
    }
    _retryOrFail();
  }

  Future<void> _finish(String spoken) async {
    if (_finished || _stopped || _busy) return;
    _busy = true;
    _partialTimer?.cancel();
    _restartTimer?.cancel();
    setState(() => _listening = false);
    _VoiceMatch? match;
    if (_isLastBookCommand(spoken)) {
      final String? title = await libraryLastBookTitle();
      if (!mounted || _finished) return;
      if (title == null) {
        setState(() {
          _listening = false;
          _message = _ar
              ? 'لسه ما فيش كتاب اتفتح قبل كده. قول اسم كتاب من المكتبة.'
              : 'No book has been opened yet. Say a book name from the library.';
        });
        _scheduleRestart();
        return;
      }
      match = _VoiceMatch(widget: LibraryScreen(openBookTitle: title));
    } else {
      match = _matchCommand(spoken, widget.strings);
    }
    if (match == null) {
      setState(() {
        _listening = false;
        _message = _ar
            ? 'ما فهمتش «$spoken». حاول تاني وقول اسم القسم، زي: افتح مواقيت الصلاة.'
            : 'I did not understand "$spoken". Try again with a section name.';
      });
      _scheduleRestart();
      return;
    }
    _finished = true;
    _generation++;
    // نقفل جلسة الاستماع ونستنى قفلها قبل قفل المستطيل، عشان جولة
    // الاستماع المستمر اللي بعدها تبدأ على ميكروفون فاضي وتلقط.
    try {
      await _speech.stop().timeout(const Duration(milliseconds: 800));
    } catch (_) {}
    try {
      await _speech.cancel().timeout(const Duration(milliseconds: 800));
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pop(match);
  }

  @override
  Widget build(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color bg = dark ? AppColors.forestGreen : const Color(0xFFF7F0E2);
    final Color fg = dark ? AppColors.cream : const Color(0xFF1D3A4D);
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.gold, width: 1.4),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                // علامة واضحة إن الوضع المستمر شغال وبيسمع دلوقتي.
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: _listening
                        ? const Color(0xFFD81B9A)
                        : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  _listening ? Icons.mic_rounded : Icons.mic_off_rounded,
                  color: const Color(0xFFD81B9A),
                  size: 30,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _message,
                    style: TextStyle(
                      color: fg,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      height: 1.4,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _stopContinuous,
                  icon: Icon(Icons.close_rounded, color: fg),
                ),
              ],
            ),
            if (_heard.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                _heard,
                textAlign: TextAlign.center,
                style: TextStyle(color: fg, fontSize: 16, height: 1.4),
              ),
            ],
            // «حاول تاني» تظهر بس لو الميكروفون نفسه مش متاح أو
            // الإذن مرفوض، لأن الوضع المستمر بيرجع يسمع لوحده في
            // باقي الحالات من غير دوس.
            if (!_listening && !_busy && !_recovering && !_starting) ...<Widget>[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => unawaited(_start()),
                icon: const Icon(Icons.mic_rounded),
                label: Text(_ar ? 'حاول تاني' : 'Try again'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  foregroundColor: const Color(0xFF132A24),
                ),
              ),
            ],
            const SizedBox(height: 12),
            // زرار إيقاف واضح وظاهر طول ما الوضع المستمر شغال.
            FilledButton.icon(
              onPressed: _stopContinuous,
              icon: const Icon(Icons.stop_circle_rounded),
              label: Text(_ar ? 'إيقاف الاستماع' : 'Stop listening'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFC62828),
                foregroundColor: Colors.white,
                minimumSize: const Size(180, 48),
                textStyle: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// دخول مباشر لباب أذكار بالصوت، بنفس متحكم التقدم المعتاد.
class _AdhkarDirectScreen extends StatefulWidget {
  const _AdhkarDirectScreen({required this.sectionId});

  final AdhkarSectionId sectionId;

  @override
  State<_AdhkarDirectScreen> createState() => _AdhkarDirectScreenState();
}

class _AdhkarDirectScreenState extends State<_AdhkarDirectScreen> {
  late final AdhkarProgressController _controller;
  late final Future<void> _loadFuture;

  @override
  void initState() {
    super.initState();
    _controller = AdhkarProgressController();
    _loadFuture = _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _loadFuture,
      builder: (BuildContext context, AsyncSnapshot<void> snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return AdhkarSectionScreen(
          sectionId: widget.sectionId,
          controller: _controller,
        );
      },
    );
  }
}
