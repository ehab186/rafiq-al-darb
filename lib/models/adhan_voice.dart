/// كتالوج أصوات الأذان المدمجة في التطبيق (assets/adhan).
/// المصدر والرخصة المعلنة في assets/adhan/ADHAN_SOURCE.md.
class AdhanVoice {
  const AdhanVoice(this.id, this.nameAr, this.nameEn);

  final String id;
  final String nameAr;
  final String nameEn;

  String get asset => 'assets/adhan/$id.mp3';
  bool get isFajr => id.startsWith('fajr_');
}

class AdhanVoices {
  static const List<AdhanVoice> all = <AdhanVoice>[
    AdhanVoice('alafasy', 'مشاري راشد العفاسي', 'Mishary Rashid Alafasy'),
    AdhanVoice('abdul_basit', 'عبد الباسط عبد الصمد', 'Abdul Basit Abdul Samad'),
    AdhanVoice('ali_mulla', 'علي بن أحمد ملا — الحرم المكي', 'Ali ibn Ahmad Mulla — Makkah Haram'),
    AdhanVoice('madinah', 'أذان الحرم المدني — المدينة المنورة', 'Madinah Haram adhan'),
    AdhanVoice('tobar', 'نصر الدين طوبار', 'Nasr El-Din Tobar'),
    AdhanVoice('shaeisha', 'أبو العينين شعيشع', 'Abu El-Enein Shaeisha'),
    AdhanVoice('refaat', 'محمد رفعت', 'Mohamed Refaat'),
    AdhanVoice('hussary', 'محمود خليل الحصري', 'Mahmoud Khalil Al-Hussary'),
    AdhanVoice('mustafa_ismail', 'مصطفى إسماعيل', 'Mustafa Ismail'),
    AdhanVoice('qatami', 'ناصر القطامي', 'Nasser Al-Qatami'),
    AdhanVoice('nuinaa', 'أحمد نعينع', 'Ahmed Naine'),
    AdhanVoice('hadrawi', 'فاروق عبد الرحمن حضراوي — الحرم المكي', 'Farouk Hadrawi — Makkah Haram'),
    AdhanVoice('banna', 'محمود علي البنا', 'Mahmoud Ali Al-Banna'),
    AdhanVoice('dosari', 'ياسر الدوسري', 'Yasser Al-Dosari'),
    AdhanVoice('aqsa', 'أذان المسجد الأقصى — القدس', 'Al-Aqsa Mosque adhan — Jerusalem'),
    AdhanVoice('quds_naji_qazzaz', 'ناجي قزاز — المسجد الأقصى', 'Naji Qazzaz — Al-Aqsa'),
    AdhanVoice('suraihi', 'عبد المجيد السريحي', 'Abdul Majid Al-Suraihi'),
    AdhanVoice('nafees', 'أحمد النفيس', 'Ahmed Al-Nufais'),
    AdhanVoice('mohamed_tarek', 'محمد طارق', 'Mohamed Tarek'),
    AdhanVoice('zahrani', 'منصور الزهراني', 'Mansour Al-Zahrani'),
    AdhanVoice('wadih_yamani', 'وديع اليمني', 'Wadih Al-Yamani'),
    AdhanVoice('daghriri', 'حمد الدغريري', 'Hamad Al-Daghriri'),
    AdhanVoice('tunis', 'أذان تونس', 'Tunisia adhan'),
    AdhanVoice('metwally', 'السيد متولي عبد العال', 'Al-Sayed Metwally Abdul Aal'),
    AdhanVoice('naqshbandi', 'الشيخ النقشبندي', 'Sheikh Al-Naqshbandi'),
    AdhanVoice('minshawi', 'محمد صديق المنشاوي', 'Mohamed Siddiq Al-Minshawi'),
    AdhanVoice('fajr_alafasy', 'أذان الفجر — مشاري راشد العفاسي', 'Fajr adhan — Mishary Rashid Alafasy'),
    AdhanVoice('fajr_abdul_basit', 'أذان الفجر — عبد الباسط عبد الصمد', 'Fajr adhan — Abdul Basit Abdul Samad'),
    AdhanVoice('fajr_madinah', 'أذان الفجر — الحرم المدني', 'Fajr adhan — Madinah Haram'),
    AdhanVoice('fajr_makkah', 'أذان الفجر — الحرم المكي', 'Fajr adhan — Makkah Haram'),
    AdhanVoice('fajr_tobar', 'أذان الفجر — نصر الدين طوبار', 'Fajr adhan — Nasr El-Din Tobar'),
    AdhanVoice('fajr_cairo', 'أذان الفجر — القاهرة، مصر', 'Fajr adhan — Cairo, Egypt'),
  ];

  static AdhanVoice byId(String? id) {
    for (final AdhanVoice voice in all) {
      if (voice.id == id) {
        return voice;
      }
    }
    return all.first;
  }

  static int indexOfId(String? id) {
    for (int i = 0; i < all.length; i++) {
      if (all[i].id == id) {
        return i;
      }
    }
    return 0;
  }
}
