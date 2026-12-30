import 'dart:async';

import 'package:geocoding/geocoding.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../l10n/app_strings.dart';
import '../models/prayer_times.dart';
import '../services/adhan_scheduler.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';

/// معالج إعداد أول مرة: تسع خطوات تظهر بعد التثبيت أو مسح
/// البيانات أو إعادة ضبط الإعدادات، وكل اختيار يتحفظ فعليًا
/// في إعدادات التطبيق الحالية ويتطبق فورًا.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with WidgetsBindingObserver {
  int _step = 0;
  String _language = 'ar';
  bool _agreed = false;
  bool _locationBusy = false;
  final TextEditingController _cityController = TextEditingController();

  // تنبيهات الصلوات الستة: الفجر، الشروق، الظهر، العصر، المغرب، العشاء.
  final Map<String, bool> _alerts = <String, bool>{
    'fajr': true,
    'sunrise': true,
    'dhuhr': true,
    'asr': true,
    'maghrib': true,
    'isha': true,
  };
  bool _qiyamEnabled = true;
  int _qiyamThird = 2; // 0 الأول، 1 الثاني، 2 الأخير.
  bool _silentDuringPrayer = false;
  bool _interactiveScreen = true;
  bool _stopByFlip = true;
  bool _stopByVolume = false;
  bool _persistentNotification = false; // مقفول افتراضيًا.
  bool _lightTheme = false; // الخلفية الداكنة هي الافتراضية.
  Map<String, bool> _permissions = const <String, bool>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refreshPermissions());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // الرجوع من صفحة إعدادات إذن في الهاتف: إعادة فحص فورية.
      unawaited(_refreshPermissions());
    }
  }

  Future<void> _refreshPermissions() async {
    final Map<String, bool> result =
        await AdhanScheduler.checkPermissions();
    if (mounted && result.isNotEmpty) {
      setState(() => _permissions = result);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cityController.dispose();
    super.dispose();
  }

  bool get _isArabic => _language == 'ar';

  /// الأردو والعربية من اليمين، وباقي اللغات من الشمال.
  bool get _isRtl => _language == 'ar' || _language == 'ur';

  String t(String ar, String en) =>
      _isArabic ? ar : AppStrings.translate(_language, en);

  void _finish(AppState state) {
    // تطبيق كل الاختيارات على إعدادات التطبيق الحالية.
    state.updateAdhanSetting('onboardingLanguage', _language);
    state.updateAdhanSetting('adhanEnabled', true);
    for (final Prayer prayer in Prayer.values) {
      state.updateAdhanSetting(
        'p_${prayer.name}_enabled',
        _alerts[prayer.name] ?? true,
      );
      state.updateAdhanSetting(
        'p_${prayer.name}_displayFullScreen',
        _interactiveScreen,
      );
    }
    state.updateAdhanSetting('sunriseEnabled', _alerts['sunrise'] ?? true);
    state.updateAdhanSetting('qiyamEnabled', _qiyamEnabled);
    state.updateAdhanSetting('qiyamThird', _qiyamThird);
    state.updateAdhanSetting('silentDuringPrayer', _silentDuringPrayer);
    state.updateAdhanSetting('interactiveAdhanScreen', _interactiveScreen);
    state.updateAdhanSetting('stopByFlip', _stopByFlip);
    state.updateAdhanSetting('stopByVolume', _stopByVolume);
    state.updateAdhanSetting('persistentNotification', _persistentNotification);
    state.setLocale(Locale(_language));
    state.setThemeMode(_lightTheme ? ThemeMode.light : ThemeMode.dark);
    state.markWelcomeSeen();
  }

  void _next(AppState state) {
    if (_step == 1 && !_agreed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t(
              'برجاء الموافقة على الشروط والأحكام أولًا',
              'Please agree to the terms and conditions first',
            ),
          ),
        ),
      );
      return;
    }
    if (_step == 1) {
      // اللغة المختارة تتطبق فورًا على التطبيق كله.
      state.setLocale(Locale(_language));
      state.updateAdhanSetting('onboardingLanguage', _language);
    }
    if (_step >= 9) {
      _finish(state);
      return;
    }
    setState(() => _step++);
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    return Directionality(
      textDirection: _isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: <Widget>[
              Expanded(
                child: _step == 0
                    ? LayoutBuilder(
                        builder:
                            (BuildContext context, BoxConstraints constraints) {
                          return SingleChildScrollView(
                            padding:
                                const EdgeInsets.fromLTRB(20, 16, 20, 20),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: constraints.maxHeight - 36,
                              ),
                              child: IntrinsicHeight(
                                child: _stepBody(state),
                              ),
                            ),
                          );
                        },
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                        child: _stepBody(state),
                      ),
              ),
              if (_step > 0) _bottomStrip(state),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomStrip(AppState state) {
    Widget cell(String label, VoidCallback onTap) {
      return Expanded(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      );
    }

    const Widget divider = SizedBox(
      width: 1,
      height: 28,
      child: ColoredBox(color: Colors.white54),
    );
    return Container(
      color: AppColors.emerald,
      child: Row(
        children: <Widget>[
          if (_step > 1) ...<Widget>[
            cell(t('السابق', 'Previous'), () => setState(() => _step--)),
            divider,
            cell(t('تخطي', 'Skip'), () => _finish(state)),
            divider,
          ],
          cell(
            _step >= 9 ? t('إنهاء', 'Finish') : t('التالي', 'Next'),
            () => _next(state),
          ),
        ],
      ),
    );
  }

  Widget _banner() {
    // بانر متناسق مع الأيقونة المعتمدة: أخضر غامق وذهبي.
    return Container(
      height: 150,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.gold, width: 1.6),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: <Color>[
            AppColors.deepGreen,
            AppColors.forestGreen,
            AppColors.emerald,
          ],
        ),
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            left: 14,
            top: 14,
            bottom: 14,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(
                'assets/images/rafiq_in_app_icon.png',
                width: 122,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const Positioned(
            right: 18,
            bottom: 18,
            left: 150,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'رفيق الدرب',
                  style: TextStyle(
                    color: AppColors.cream,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'كل ما يحتاجه المسلم في تطبيق واحد',
                  style: TextStyle(
                    color: Color(0xFFE8C87A),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _title(String text) {
    // عنوان كل خطوة داخل مستطيل أفقي أصفر زي مستطيل اللغة،
    // والكلمة في النص وكبيرة تملأ المستطيل.
    return Container(
      width: double.infinity,
      height: 60,
      margin: const EdgeInsets.only(top: 16, bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.center,
      color: const Color(0xFFF2C94C),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: Colors.black87,
          ),
        ),
      ),
    );
  }

  Widget _switchRow(String label, bool value, ValueChanged<bool> onChanged) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: const TextStyle(fontSize: 16)),
      trailing: Switch(value: value, onChanged: onChanged),
    );
  }

  Widget _stepBody(AppState state) {
    switch (_step) {
      case 0:
        return _welcomeStep(state);
      case 1:
        return _languageStep(state);
      case 2:
        return _locationStep(state);
      case 3:
        return _alertsStep();
      case 4:
        return _qiyamStep();
      case 5:
        return _prayerSettingsStep();
      case 6:
        return _adhanSettingsStep();
      case 7:
        return _persistentStep(state);
      case 8:
        return _permissionsStep(state);
      default:
        return _themeStep();
    }
  }

  Widget _welcomeStep(AppState state) {
    return Column(
      children: <Widget>[
        const SizedBox(height: 24),
        ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Image.asset(
            'assets/images/rafiq_in_app_icon.png',
            width: 150,
            height: 150,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'RAFIQ AL DARB',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 3,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'رفيق الدرب',
          style: TextStyle(fontSize: 36, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          'كل ما يحتاجه المسلم في تطبيق واحد',
          style: TextStyle(fontSize: 16),
        ),
        const SizedBox(height: 26),
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 190),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 30),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.gold, width: 1.6),
          ),
          child: const Text(
            'رفيق الدرب تطبيق مجاني خالص لوجه الله تعالى وخالي تمامًا '
            'من الإعلانات، نسألكم الدعاء بظهر الغيب.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              height: 1.8,
            ),
          ),
        ),
        const Spacer(),
        const SizedBox(height: 26),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => setState(() => _step = 1),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.emerald,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 18),
            ),
            child: const Text('إغلاق', style: TextStyle(fontSize: 19)),
          ),
        ),
      ],
    );
  }

  Widget _languageStep(AppState state) {
    const List<List<String>> languages = <List<String>>[
      <String>['ar', 'العربية'],
      <String>['en', 'English'],
      <String>['fr', 'Français'],
      <String>['id', 'Indonesia'],
      <String>['tr', 'Türkçe'],
      <String>['ur', 'اردو - URDU'],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _banner(),
        _title(t('اللغة', 'Language')),
        for (final List<String> lang in languages)
          RadioListTile<String>(
            value: lang[0],
            groupValue: _language,
            onChanged: (String? v) =>
                setState(() => _language = v ?? 'ar'),
            title: Text(lang[1], style: const TextStyle(fontSize: 17)),
            contentPadding: EdgeInsets.zero,
          ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.gold),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                t(
                  'حتى تتمكن من استخدام رفيق الدرب لابد من الموافقة أولًا على الشروط والأحكام.',
                  'To use Rafiq Al Darb you must first agree to the terms and conditions.',
                ),
                style: const TextStyle(fontSize: 15, height: 1.6),
              ),
              // Wrap بدل Row عشان الشاشات الضيقة والخط الكبير:
              // رابط الشروط ينزل سطر تاني بدل ما يزحم الصف ويفيض.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Checkbox(
                        value: _agreed,
                        onChanged: (bool? v) =>
                            setState(() => _agreed = v ?? false),
                      ),
                      Text(t('أوافق', 'I agree')),
                    ],
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (BuildContext context) =>
                              const TermsScreen(),
                        ),
                      );
                    },
                    child: Text(
                      t('الشروط والأحكام', 'Terms and conditions'),
                      style: const TextStyle(
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _locationStep(AppState state) {
    Widget bigButton(String label, VoidCallback? onTap) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.emerald,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: Text(label, style: const TextStyle(fontSize: 17)),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _banner(),
        _title(t('إعدادات المكان', 'Location settings')),
        bigButton(t('يدوي', 'Manual'), () => _manualSheet(state)),
        const SizedBox(height: 14),
        bigButton(
          _locationBusy
              ? t('جاري تحديد المكان...', 'Locating...')
              : t('تلقائي', 'Automatic'),
          _locationBusy ? null : () => _automatic(state),
        ),
        if (state.hasLocation) ...<Widget>[
          const SizedBox(height: 18),
          Text(
            '${t('مكانك الحالي', 'Your current place')}: '
            '${state.city ?? ''}${state.country != null ? '، ${state.country}' : ''}',
            style: const TextStyle(fontSize: 16),
          ),
        ],
      ],
    );
  }

  Future<void> _automatic(AppState state) async {
    setState(() => _locationBusy = true);
    // طلب إذن الموقع من النظام نفسه: «السماح عند استخدام
    // التطبيق فقط» أو «رفض» بصياغة أندرويد الرسمية.
    await state.refreshLocation();
    if (!mounted) {
      return;
    }
    setState(() => _locationBusy = false);
    if (!state.hasLocation) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t(
              'لم يتم تحديد المكان، جرّب البحث اليدوي',
              'Location was not determined, try manual search',
            ),
          ),
        ),
      );
      return;
    }
    final int offset = DateTime.now().timeZoneOffset.inMinutes;
    final String gmt =
        'GMT${offset >= 0 ? '+' : '-'}${(offset.abs() ~/ 60)}'
        '${offset % 60 == 0 ? '' : ':${(offset.abs() % 60).toString().padLeft(2, '0')}'}';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(Icons.location_on, color: AppColors.emerald),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      t('تحديد تلقائي للمكان', 'Automatic location'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 32),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.gold),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      t('مكانك الحالي', 'Your current place'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${state.country ?? ''}، ${state.city ?? ''}',
                      style: const TextStyle(fontSize: 16),
                    ),
                    Text(
                      '${t('خط العرض', 'Latitude')}: '
                      '${state.latitude?.toStringAsFixed(4)}، '
                      '${t('خط الطول', 'Longitude')}: '
                      '${state.longitude?.toStringAsFixed(4)}',
                    ),
                    Text(gmt),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: Text(t('التفاصيل', 'Details')),
                      children: <Widget>[
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            '${t('النطاق الزمني', 'Time zone')}: $gmt',
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.check_circle,
                              color: AppColors.emerald),
                          title: Text(
                            t(
                              'التوقيت الصيفي متوقف',
                              'Daylight saving is off',
                            ),
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            t(
                              'طريقة الحساب: الهيئة العامة المصرية للمساحة',
                              'Calculation: Egyptian General Authority of Survey',
                            ),
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            t(
                              'المذهب: الشافعي - المالكي - الحنبلي',
                              'Madhab: Shafi\'i - Maliki - Hanbali',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      child: Text(t('إلغاء', 'Cancel')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.emerald,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        state.setCalculationMethod(
                          CalculationMethod.egyptian,
                        );
                        state.setAsrMadhab(
                          AsrMadhab.shafiiMalikiHanbali,
                        );
                        Navigator.of(sheetContext).pop();
                      },
                      child: Text(t('حفظ التغييرات', 'Save changes')),
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _manualSheet(state);
                },
                child: Text(
                  t('أو استخدم البحث اليدوي', 'Or use manual search'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _manualSheet(AppState state) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        bool busy = false;
        String? error;
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                18,
                20,
                24 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    t('بحث يدوي عن مدينة', 'Manual city search'),
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _cityController,
                    decoration: InputDecoration(
                      hintText: t(
                        'اكتب اسم المدينة، مثال: الإسكندرية، مصر',
                        'City name, e.g. Alexandria, Egypt',
                      ),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  if (error != null) ...<Widget>[
                    const SizedBox(height: 10),
                    Text(error!, style: const TextStyle(color: Colors.red)),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.emerald,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: busy
                        ? null
                        : () async {
                            final String query = _cityController.text.trim();
                            if (query.isEmpty) {
                              return;
                            }
                            setSheetState(() {
                              busy = true;
                              error = null;
                            });
                            try {
                              final Geocoding geocoding = Geocoding(
                                locale: Locale(_language),
                              );
                              final List<Location> found =
                                  await geocoding.locationFromAddress(query);
                              if (found.isEmpty) {
                                throw StateError('not found');
                              }
                              final Location loc = found.first;
                              String? city;
                              String? country;
                              try {
                                final List<Placemark> marks =
                                    await geocoding.placemarkFromCoordinates(
                                  loc.latitude,
                                  loc.longitude,
                                );
                                if (marks.isNotEmpty) {
                                  city = marks.first.locality ??
                                      marks.first.administrativeArea;
                                  country = marks.first.country;
                                }
                              } catch (_) {
                                // الاسم من نص البحث نفسه يكفي.
                              }
                              await state.setManualLocation(
                                city: city ?? query,
                                country: country ?? '',
                                latitude: loc.latitude,
                                longitude: loc.longitude,
                              );
                              if (sheetContext.mounted) {
                                Navigator.of(sheetContext).pop();
                              }
                            } catch (_) {
                              setSheetState(() {
                                busy = false;
                                error = t(
                                  'لم نجد هذه المدينة، راجع الاسم وحاول تاني',
                                  'City not found, check the name and retry',
                                );
                              });
                            }
                          },
                    child: Text(
                      busy
                          ? t('جاري البحث...', 'Searching...')
                          : t('بحث وحفظ', 'Search and save'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    if (mounted) {
      setState(() {});
    }
  }

  Widget _alertsStep() {
    const List<List<String>> rows = <List<String>>[
      <String>['fajr', 'الفجر', 'Fajr'],
      <String>['sunrise', 'الشروق', 'Sunrise'],
      <String>['dhuhr', 'الظهر', 'Dhuhr'],
      <String>['asr', 'العصر', 'Asr'],
      <String>['maghrib', 'المغرب', 'Maghrib'],
      <String>['isha', 'العشاء', 'Isha'],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _banner(),
        _title(t('إعدادات التنبيه', 'Notification settings')),
        for (final List<String> row in rows)
          _switchRow(
            t(row[1], row[2]),
            _alerts[row[0]] ?? true,
            (bool v) => setState(() => _alerts[row[0]] = v),
          ),
      ],
    );
  }

  Widget _qiyamStep() {
    const List<List<String>> thirds = <List<String>>[
      <String>['الثلث الأول من الليل', 'First third of the night'],
      <String>['الثلث الثاني من الليل', 'Second third of the night'],
      <String>['الثلث الأخير من الليل', 'Last third of the night'],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _banner(),
        _title(t('إعدادات التنبيه', 'Notification settings')),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.gold),
          ),
          child: Column(
            children: <Widget>[
              _switchRow(
                t('تذكير قيام الليل', 'Qiyam al-layl reminder'),
                _qiyamEnabled,
                (bool v) => setState(() => _qiyamEnabled = v),
              ),
              for (int i = 0; i < thirds.length; i++)
                RadioListTile<int>(
                  value: i,
                  groupValue: _qiyamThird,
                  selected: i == _qiyamThird,
                  selectedTileColor: AppColors.gold.withAlpha(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  secondary: i == _qiyamThird
                      ? const Icon(
                          Icons.check_circle,
                          color: AppColors.emerald,
                          size: 26,
                        )
                      : null,
                  onChanged: _qiyamEnabled
                      ? (int? v) => setState(() => _qiyamThird = v ?? 2)
                      : null,
                  title: Text(
                    t(thirds[i][0], thirds[i][1]),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: i == _qiyamThird
                          ? FontWeight.w800
                          : FontWeight.w400,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              const Divider(),
              _switchRow(
                t('تفعيل صامت أثناء الصلاة', 'Silent mode during prayer'),
                _silentDuringPrayer,
                (bool v) => setState(() => _silentDuringPrayer = v),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _prayerSettingsStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _banner(),
        _title(t('إعدادات الصلاة', 'Prayer settings')),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.gold),
          ),
          child: _switchRow(
            t(
              'تنشيط شاشة الأذان مع المناظر الطبيعية بشكل تفاعلي',
              'Interactive adhan screen with natural scenery',
            ),
            _interactiveScreen,
            (bool v) => setState(() => _interactiveScreen = v),
          ),
        ),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Image.asset(
                'assets/adhan_themes/sunrise_sunset.jpg',
                height: 260,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
              const Text(
                'الله أكبر، الله أكبر',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  shadows: <Shadow>[
                    Shadow(color: Colors.black54, blurRadius: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _adhanSettingsStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _banner(),
        _title(t('إعدادات تنبيه الأذان', 'Adhan alert settings')),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.gold),
          ),
          child: Column(
            children: <Widget>[
              _switchRow(
                t(
                  'قفل الأذان عند قلب الهاتف',
                  'Stop adhan by flipping the phone',
                ),
                _stopByFlip,
                (bool v) => setState(() => _stopByFlip = v),
              ),
              const Divider(),
              _switchRow(
                t(
                  'قفل الأذان عند الضغط على أزرار التحكم بالصوت',
                  'Stop adhan with the volume buttons',
                ),
                _stopByVolume,
                (bool v) => setState(() => _stopByVolume = v),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _persistentStep(AppState state) {
    final PrayerEntry? next = state.schedule?.nextAfter(DateTime.now());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _banner(),
        _title(t('إعدادات الإشعار الدائم', 'Persistent notification')),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.gold),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _switchRow(
                t('الإشعار الدائم', 'Persistent notification'),
                _persistentNotification,
                (bool v) => setState(() => _persistentNotification = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.forestGreen,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  'assets/images/rafiq_in_app_icon.png',
                  width: 46,
                  height: 46,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      next == null
                          ? t('العصر', 'Asr')
                          : t(
                              next.prayer.nameAr,
                              next.prayer.nameEn,
                            ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      t(
                        'الوقت المتبقي على الصلاة القادمة',
                        'Time remaining to the next prayer',
                      ),
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// شاشة أذونات الهاتف: خطوات هادية مرة واحدة أثناء الإعداد
  /// عشان الأذان والتنبيهات توصل في وقتها، وكل خطوة زرار
  /// «فعّل» يودي لصفحة إعدادات الهاتف الصح ويرجع يتحقق.
  Widget _permissionsStep(AppState state) {
    bool confirmed(String key) => state.adhanSettings[key] == true;
    final List<List<Object>> steps = <List<Object>>[
      <Object>['notifications', t('إذن الإشعارات', 'Notifications permission'), t('عشان إشعار الأذان والتنبيهات يظهروا', 'So adhan and reminder notifications appear'), _permissions['notifications'] ?? false],
      <Object>['exactAlarm', t('المنبهات الدقيقة', 'Exact alarms'), t('عشان الأذان يأذن في وقته بالظبط مش متأخر', 'So the adhan calls exactly on time'), _permissions['exactAlarm'] ?? false],
      <Object>['fullScreen', t('شاشة العرض الكاملة', 'Full-screen display'), t('عشان مشهد الأذان ينور على الشاشة المقفولة', 'So the adhan scene lights the locked screen'), _permissions['fullScreen'] ?? false],
      <Object>['notificationDisplay', t('الإشعارات المنبثقة وشاشة القفل', 'Floating and lock-screen notifications'), t('فعّل «الإشعارات المنبثقة» وخلي عرض الإشعارات على شاشة القفل مفتوحًا، ثم ارجع هنا', 'Enable floating notifications and lock-screen display, then come back'), confirmed('notificationDisplayConfirmed')],
      <Object>['lockScreenDisplay', t('العرض على شاشة القفل', 'Show on lock screen'), t('من أذونات التطبيق فعّل «العرض على شاشة القفل» عشان مشهد الأذان يظهر فوق القفل، ثم ارجع هنا', 'In app permissions enable Show on lock screen so the adhan scene appears over the lock, then come back'), confirmed('lockScreenDisplayConfirmed')],
      <Object>['backgroundPopup', t('عرض النوافذ المنبثقة أثناء العمل في الخلفية', 'Display pop-up windows while running in the background'), t('من أذونات التطبيق فعّل «عرض النوافذ المنبثقة أثناء العمل في الخلفية» عشان شاشة الأذان تفتح لوحدها في وقتها، ثم ارجع هنا', 'In app permissions enable Display pop-up windows while running in the background so the adhan screen opens by itself on time, then come back'), confirmed('backgroundPopupConfirmed')], 
      <Object>['autostart', t('التشغيل التلقائي', 'Autostart'), t('فعّل التشغيل التلقائي لرفيق الدرب ثم ارجع هنا', 'Enable autostart for Rafiq Al Darb, then come back'), confirmed('autostartConfirmed')],
      <Object>['battery', t('من غير قيود بطارية', 'No battery restrictions'), t('اختار «من غير قيود» عشان النظام ما يأجلش الأذان', 'Choose unrestricted so the system never delays the adhan'), _permissions['battery'] ?? false],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _banner(),
        _title(t('أذونات الهاتف', 'Phone permissions')),
        Text(
          t(
            'دي خطوات بسيطة مرة واحدة بس، عشان الأذان والتنبيهات يوصلوك في وقتها. دوس «فعّل» جنب كل خطوة، ظبطها في إعدادات الهاتف، وارجع هنا هتلاقي علامة الصح ظهرت. ولو تخطيتها دلوقتي تقدر تكملها بعدين من الإعدادات.',
            'These are simple one-time steps so the adhan and reminders reach you on time. Tap Enable beside each step, set it in the phone settings, and come back to see the check mark. You can also finish them later from Settings.',
          ),
          style: const TextStyle(fontSize: 15, height: 1.6),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.gold),
          ),
          child: Column(
            children: <Widget>[
              for (final List<Object> step in steps)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        step[3] == true
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: step[3] == true
                            ? AppColors.emerald
                            : AppColors.gold,
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              step[1] as String,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              step[2] as String,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (step[3] != true)
                        FilledButton(
                          onPressed: () async {
                            await AdhanScheduler.openPermissionSetting(
                              step[0] as String,
                            );
                            if (step[0] == 'autostart') {
                              state.updateAdhanSetting(
                                'autostartConfirmed',
                                true,
                              );
                            }
                            if (step[0] == 'lockScreenDisplay') {
                              state.updateAdhanSetting(
                                'lockScreenDisplayConfirmed',
                                true,
                              );
                            }
                            if (step[0] == 'backgroundPopup') {
                              state.updateAdhanSetting(
                                'backgroundPopupConfirmed',
                                true,
                              );
                            }
                            if (step[0] == 'notificationDisplay') {
                              state.updateAdhanSetting(
                                'notificationDisplayConfirmed',
                                true,
                              );
                            }
                            await _refreshPermissions();
                          },
                          child: Text(t('فعّل', 'Enable')),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _themeStep() {
    Widget option(String label, bool light, Color bg, Color fg) {
      final bool selected = _lightTheme == light;
      return Expanded(
        child: InkWell(
          onTap: () => setState(() => _lightTheme = light),
          child: Column(
            children: <Widget>[
              Container(
                height: 150,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: selected ? AppColors.gold : Colors.grey,
                    width: selected ? 2.4 : 1,
                  ),
                ),
                child: Center(
                  child: Text(
                    'رفيق الدرب',
                    style: TextStyle(
                      color: fg,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(label, style: const TextStyle(fontSize: 16)),
              Radio<bool>(
                value: light,
                groupValue: _lightTheme,
                onChanged: (bool? v) =>
                    setState(() => _lightTheme = v ?? false),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _banner(),
        _title(t('سمات البرنامج', 'App themes')),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            option(
              t('الخلفية الفاتحة', 'Light background'),
              true,
              AppColors.ivory,
              AppColors.deepGreen,
            ),
            const SizedBox(width: 14),
            option(
              t('الخلفية الداكنة', 'Dark background'),
              false,
              AppColors.deepGreen,
              AppColors.cream,
            ),
          ],
        ),
      ],
    );
  }
}

/// صفحة الشروط والأحكام بالنص المعتمد من المستخدم.
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  static const List<List<String>> _sections = <List<String>>[
    <String>[
      '1. طبيعة التطبيق',
      'رفيق الدرب تطبيق إسلامي مجاني خالص لوجه الله تعالى، خالٍ تمامًا '
          'من الإعلانات والمشتريات والاشتراكات المدفوعة، ولا يجمع بيانات '
          'المستخدم ولا يتتبعه ولا يشارك معلوماته مع أي جهة.',
    ],
    <String>[
      '2. الاستخدام',
      'باستخدامك التطبيق فأنت توافق على هذه الشروط. التطبيق مقدم لخدمة '
          'المسلم في صلاته وقرآنه وأذكاره، ويُستخدم في الأغراض المشروعة فقط.',
    ],
    <String>[
      '3. الخصوصية',
      'بياناتك وإعداداتك محفوظة على جهازك فقط. إذن الموقع يُستخدم لحساب '
          'مواقيت الصلاة واتجاه القبلة في مدينتك، ولا يُرسل موقعك إلى أي '
          'خادم ولا يُشارك مع أي طرف.',
    ],
    <String>[
      '4. المواقيت والأذان',
      'مواقيت الصلاة محسوبة فلكيًا حسب طريقة الحساب التي تختارها، وقد '
          'تختلف دقائق بسيطة عن التقاويم الرسمية في بلدك. أنت مسؤول عن '
          'اختيار طريقة الحساب المناسبة لبلدك، وعن منح التطبيق أذونات '
          'الإشعارات والمنبهات حتى يصلك الأذان في وقته.',
    ],
    <String>[
      '5. المحتوى',
      'النص القرآني منقول حرفيًا من مصدره المعتمد، والأذكار موثقة من '
          'القرآن والسنة الصحيحة مع مصادرها. التلاوات والأصوات والصور ملك '
          'لأصحابها ومستخدمة بإذنهم أو من مصادر مفتوحة، وأي محتوى يثبت أن '
          'له صاحب حق يطلب إزالته يُزال فورًا.',
    ],
    <String>[
      '6. المسؤولية',
      'يبذل التطبيق أقصى جهد في صحة المحتوى والمواقيت، لكنه لا يتحمل '
          'مسؤولية أي ضرر ينتج عن اعتماد كلي عليه دون تحقق، خاصة في '
          'مواقيت الصلاة والصيام.',
    ],
    <String>[
      '7. التعديل',
      'قد تُحدّث هذه الشروط مع تطور التطبيق، واستمرارك في استخدامه بعد '
          'التحديث يعني موافقتك عليها.',
    ],
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الشروط والأحكام')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: <Widget>[
          const Text(
            'الشروط والأحكام - تطبيق رفيق الدرب',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          for (final List<String> section in _sections) ...<Widget>[
            Text(
              section[0],
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              section[1],
              style: const TextStyle(fontSize: 15, height: 1.7),
            ),
            const SizedBox(height: 16),
          ],
          const Text(
            'نسألكم الدعاء بظهر الغيب.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}