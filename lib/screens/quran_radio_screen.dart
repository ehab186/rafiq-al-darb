import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/quran_audio_service.dart';

/// إذاعة واحدة في قسم إذاعات القرآن.
class _Station {
  const _Station({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.country,
    required this.url,
    this.nightUrl,
  });

  final String id;
  final String name;
  final String description;

  /// general / reciters / tafsir / ruqyah
  final String category;
  final String country;
  final String url;

  /// رابط بديل لليل (أذكار المساء بدل الصباح).
  final String? nightUrl;

  String get streamUrl {
    final String? night = nightUrl;
    if (night == null) return url;
    final int hour = DateTime.now().hour;
    return (hour >= 5 && hour < 17) ? url : night;
  }
}

const List<_Station> _stations = <_Station>[
  _Station(
    id: 'cairo',
    name: 'إذاعة القرآن الكريم القاهرة',
    description: 'البث المباشر الرسمي لجمهورية مصر العربية',
    category: 'general',
    country: 'مصر',
    url: 'https://stream.radiojar.com/8s5u5tpdtwzuv',
  ),
  _Station(
    id: 'makkah',
    name: 'إذاعة القرآن الكريم مكة المكرمة',
    description: 'تراتيل وتلاوات الحرم المكي الشريف',
    category: 'general',
    country: 'السعودية',
    url: 'https://stream.radiojar.com/4wqre23fytzuv',
  ),
  _Station(
    id: 'abdulbasit',
    name: 'عبد الباسط عبد الصمد',
    description: 'المصحف المجود بتلاوة نادرة وخاشعة',
    category: 'reciters',
    country: 'مصر',
    url: 'https://backup.qurango.net/radio/abdulbasit_abdulsamad_mojawwad',
  ),
  _Station(
    id: 'minshawi',
    name: 'محمد صديق المنشاوي',
    description: 'المصحف المرتل برواية حفص عن عاصم',
    category: 'reciters',
    country: 'مصر',
    url: 'https://backup.qurango.net/radio/mohammed_siddiq_alminshawi',
  ),
  _Station(
    id: 'hussary',
    name: 'محمود خليل الحصري',
    description: 'المصحف المرتل برواية حفص عن عاصم',
    category: 'reciters',
    country: 'مصر',
    url: 'https://backup.qurango.net/radio/mahmoud_khalil_alhussary',
  ),
  _Station(
    id: 'alafasy',
    name: 'مشاري راشد العفاسي',
    description: 'المصحف المرتل برواية حفص عن عاصم',
    category: 'reciters',
    country: 'الكويت',
    url: 'https://backup.qurango.net/radio/mishary_alafasi',
  ),
  _Station(
    id: 'muaiqly',
    name: 'ماهر المعيقلي',
    description: 'المصحف المرتل برواية حفص عن عاصم',
    category: 'reciters',
    country: 'السعودية',
    url: 'https://backup.qurango.net/radio/maher',
  ),
  _Station(
    id: 'sudais',
    name: 'عبد الرحمن السديس',
    description: 'المصحف المرتل برواية حفص عن عاصم',
    category: 'reciters',
    country: 'السعودية',
    url: 'https://backup.qurango.net/radio/abdulrahman_alsudaes',
  ),
  _Station(
    id: 'ghamdi',
    name: 'سعد الغامدي',
    description: 'المصحف المرتل برواية حفص عن عاصم',
    category: 'reciters',
    country: 'السعودية',
    url: 'https://backup.qurango.net/radio/saad_alghamdi',
  ),
  _Station(
    id: 'dosari',
    name: 'ياسر الدوسري',
    description: 'المصحف المرتل برواية حفص عن عاصم',
    category: 'reciters',
    country: 'السعودية',
    url: 'https://backup.qurango.net/radio/yasser_aldosari',
  ),
  _Station(
    id: 'qatami',
    name: 'ناصر القطامي',
    description: 'المصحف المرتل برواية حفص عن عاصم',
    category: 'reciters',
    country: 'السعودية',
    url: 'https://backup.qurango.net/radio/nasser_alqatami',
  ),
  _Station(
    id: 'shuraim',
    name: 'سعود الشريم',
    description: 'المصحف المرتل برواية حفص عن عاصم',
    category: 'reciters',
    country: 'السعودية',
    url: 'https://backup.qurango.net/radio/saud_alshuraim',
  ),
  _Station(
    id: 'shatri',
    name: 'أبو بكر الشاطري',
    description: 'المصحف المرتل برواية حفص عن عاصم',
    category: 'reciters',
    country: 'السعودية',
    url: 'https://backup.qurango.net/radio/shaik_abu_bakr_al_shatri',
  ),
  _Station(
    id: 'tafsir',
    name: 'تفسير القرآن الكريم',
    description: 'المختصر في تفسير القرآن الكريم وبيان معانيه',
    category: 'tafsir',
    country: 'السعودية',
    url: 'https://backup.qurango.net/radio/mukhtasartafsir',
  ),
  _Station(
    id: 'fatwa',
    name: 'الفتاوى العامة والشرعية',
    description: 'الفتاوى والأحكام الشرعية الميسرة لكبار العلماء',
    category: 'tafsir',
    country: 'السعودية',
    url: 'https://backup.qurango.net/radio/fatwa',
  ),
  _Station(
    id: 'baqarah',
    name: 'إذاعة سورة البقرة',
    description: 'تلاوات متواصلة لسورة البقرة بأصوات كبار القراء',
    category: 'general',
    country: 'السعودية',
    url: 'https://backup.qurango.net/radio/albaqarah',
  ),
  _Station(
    id: 'ruqyah',
    name: 'إذاعة الرقية الشرعية',
    description: 'رقية شرعية من القرآن الكريم والسنة النبوية',
    category: 'ruqyah',
    country: 'السعودية',
    url: 'https://backup.qurango.net/radio/roqiah',
  ),
  _Station(
    id: 'adhkar',
    name: 'أذكار اليوم والليلة',
    description: 'أذكار الصباح والمساء واليقظة والنوم على مدار الساعة',
    category: 'ruqyah',
    country: 'السعودية',
    url: 'https://backup.qurango.net/radio/athkar_sabah',
    nightUrl: 'https://backup.qurango.net/radio/athkar_masa',
  ),
];

const Map<String, String> _categoryLabels = <String, String>{
  'general': 'إذاعات عامة',
  'reciters': 'مشاهير القراء',
  'tafsir': 'تفسير وعلوم القرآن',
  'ruqyah': 'رقية وأدعية',
};

/// أسماء الإذاعات، تستخدمها الأوامر الصوتية لفتح إذاعة بالاسم.
List<String> get radioStationNames =>
    _stations.map((_Station s) => s.name).toList();

/// إذاعة مفضلة يعرضها قسم المفضلة.
class RadioFavoriteStation {
  const RadioFavoriteStation({
    required this.id,
    required this.name,
    required this.description,
  });

  final String id;
  final String name;
  final String description;
}

/// الإذاعات المفضلة المحفوظة، لقسم المفضلة.
Future<List<RadioFavoriteStation>> radioFavoriteStations() async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final Set<String> ids =
      (prefs.getStringList('quran_radio_favorites') ?? <String>[]).toSet();
  return <RadioFavoriteStation>[
    for (final _Station station in _stations)
      if (ids.contains(station.id))
        RadioFavoriteStation(
          id: station.id,
          name: station.name,
          description: station.description,
        ),
  ];
}

/// إلغاء تفضيل إذاعة من قسم المفضلة.
Future<void> removeRadioFavoriteStation(String id) async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final Set<String> ids =
      (prefs.getStringList('quran_radio_favorites') ?? <String>[]).toSet()
        ..remove(id);
  await prefs.setStringList('quran_radio_favorites', ids.toList());
}

/// منفذ أوامر صوتية داخل قسم الإذاعات المفتوح حاليًا: «شغل
/// عبد الباسط عبد الصمد» وهو جوه القسم يتشغّل في الإذاعة في
/// مكانه، مش في صوتيات المصحف، فالسياق الحالي يتحكم.
final ValueNotifier<void Function(String)?> quranRadioVoiceAction =
    ValueNotifier<void Function(String)?>(null);

/// مراقب تنقل يعرف هل قسم الإذاعات هو الصفحة اللي قدام المستخدم
/// فعلًا، فلو اتفتحت صفحة فوقه ما يبقاش هو السياق الحالي.
final RouteObserver<ModalRoute<void>> quranRadioRouteObserver =
    RouteObserver<ModalRoute<void>>();

class QuranRadioScreen extends StatefulWidget {
  const QuranRadioScreen({super.key, this.openStationName, this.openFilter});

  /// إذاعة تُفتح وتُشغّل مباشرة عند الدخول (أمر صوتي بالاسم).
  final String? openStationName;

  /// فلتر يُفتح عند الدخول: favorites/general/reciters/tafsir/ruqyah.
  final String? openFilter;

  @override
  State<QuranRadioScreen> createState() => _QuranRadioScreenState();
}

class _QuranRadioScreenState extends State<QuranRadioScreen>
    with RouteAware {
  static const String _favoritesKey = 'quran_radio_favorites';

  String _filter = 'all';
  String _query = '';
  Set<String> _favorites = <String>{};
  String? _expandedId;
  double _volume = 1;
  void Function(String)? _voiceHandler;

  @override
  void initState() {
    super.initState();
    _voiceHandler = _handleVoiceAction;
    quranRadioVoiceAction.value = _voiceHandler;
    if (widget.openFilter != null) _filter = widget.openFilter!;
    unawaited(_loadFavorites());
    final String? wanted = widget.openStationName;
    if (wanted != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final _Station station in _stations) {
          if (station.name == wanted && mounted) {
            unawaited(_play(station));
            break;
          }
        }
      });
    }
  }

  /// تنفيذ أمر صوتي داخل قسم الإذاعات المفتوح: تشغيل محطة بالاسم
  /// في مكانها. القرآن أو الإذاعة يفضلوا شغالين بعد الخروج من
  /// الصفحة عشان المستخدم يقفل الشاشة ويسمع، ويقفلوا بإيده بس.
  void _handleVoiceAction(String action) {
    if (!mounted) return;
    if (action.startsWith('station:')) {
      final String wanted = action.substring(8);
      for (final _Station station in _stations) {
        if (station.name == wanted) {
          unawaited(_play(station));
          break;
        }
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ModalRoute<void>? route = ModalRoute.of(context);
    if (route != null) quranRadioRouteObserver.subscribe(this, route);
  }

  @override
  void didPushNext() {
    // صفحة تانية بقت قدام المستخدم: الإذاعات مش السياق الحالي.
    if (quranRadioVoiceAction.value == _voiceHandler) {
      quranRadioVoiceAction.value = null;
    }
  }

  @override
  void didPopNext() {
    // رجعنا لقسم الإذاعات: هو السياق الحالي من جديد.
    quranRadioVoiceAction.value = _voiceHandler;
  }

  @override
  void dispose() {
    quranRadioRouteObserver.unsubscribe(this);
    if (quranRadioVoiceAction.value == _voiceHandler) {
      quranRadioVoiceAction.value = null;
    }
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _favorites = (prefs.getStringList(_favoritesKey) ?? <String>[]).toSet();
    });
  }

  Future<void> _toggleFavorite(String id) async {
    setState(() {
      if (!_favorites.remove(id)) _favorites.add(id);
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoritesKey, _favorites.toList());
  }

  List<_Station> get _visible {
    return _stations.where((_Station s) {
      final bool inFilter = switch (_filter) {
        'all' => true,
        'favorites' => _favorites.contains(s.id),
        _ => s.category == _filter,
      };
      if (!inFilter) return false;
      if (_query.trim().isEmpty) return true;
      final String q = _query.trim();
      return s.name.contains(q) ||
          s.description.contains(q) ||
          (_categoryLabels[s.category] ?? '').contains(q);
    }).toList();
  }

  Future<void> _play(_Station station) async {
    setState(() => _expandedId = station.id);
    try {
      await QuranAudioService.playRadio(
        station.id,
        station.streamUrl,
        title: station.name,
        text: 'بث مباشر - إذاعات القرآن الكريم',
      );
      await QuranAudioService.setVolume(_volume);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر تشغيل البث، تأكد من اتصالك بالإنترنت'),
        ),
      );
    }
  }

  Future<void> _togglePlayPause(_Station station) async {
    final bool playing =
        QuranAudioService.radioPlayingKey.value == station.id &&
        !QuranAudioService.isPaused.value;
    if (playing) {
      await QuranAudioService.pause();
    } else if (QuranAudioService.radioPlayingKey.value == station.id) {
      await QuranAudioService.resume();
    } else {
      await _play(station);
    }
    if (mounted) setState(() {});
  }

  Future<void> _exitExpanded() async {
    await QuranAudioService.stop();
    if (mounted) setState(() => _expandedId = null);
  }

  // ألوان الوضع الفاتح زي باقي صفحات التطبيق: خلفية كريمي
  // ومستطيلات بأزرق عداد الوقت التنازلي في الرئيسية.
  static const Color _creamBackground = Color(0xFFF7F0E2);
  static const Color _countdownBlue = Color(0xFF2E6C9E);
  static const Color _onCard = Color(0xFFFBF6EA);
  static const Color _onCardVariant = Color(0xFFD7E7F3);
  static const Color _darkText = Color(0xFF132A24);

  bool _dark = true;

  List<Color> get _cardGradient => _dark
      ? const <Color>[Color(0xFF0D3B30), Color(0xFF0D3B30)]
      : <Color>[
          Color.lerp(_countdownBlue, Colors.black, 0.24)!,
          Color.lerp(_countdownBlue, Colors.black, 0.30)!,
        ];

  Color get _cardText => _onCard;
  Color get _cardSubText => _onCardVariant;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool dark = theme.brightness == Brightness.dark;
    _dark = dark;
    final Color cardColor = dark ? colors.surfaceContainer : _countdownBlue;

    return Scaffold(
      backgroundColor: dark ? null : _creamBackground,
      appBar: AppBar(
        backgroundColor: dark ? null : _creamBackground,
        foregroundColor: dark ? null : _darkText,
        title: const Text(
          'إذاعات القرآن الكريم',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        actions: const <Widget>[
          Padding(
            padding: EdgeInsetsDirectional.only(end: 16),
            child: Icon(Icons.nightlight_round, color: Color(0xFFD69E1C)),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              onChanged: (String v) => setState(() => _query = v),
              style: TextStyle(color: dark ? null : _darkText),
              decoration: InputDecoration(
                hintText: 'ابحث عن إذاعة، قارئ أو موضوع',
                hintStyle: TextStyle(
                  color: dark ? null : const Color(0xFF4C5F55),
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: dark ? null : _countdownBlue,
                ),
                filled: !dark,
                fillColor: const Color(0xFFFBF6EA),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: dark ? colors.outline : _countdownBlue,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: dark
                        ? colors.outlineVariant
                        : _countdownBlue.withValues(alpha: 0.55),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: dark ? colors.primary : _countdownBlue,
                    width: 1.6,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: <Widget>[
                _filterChip('all', 'الكل', Icons.check_rounded),
                _filterChip('favorites', 'المفضلة', Icons.favorite_rounded),
                _filterChip('general', 'إذاعات عامة', null),
                _filterChip('reciters', 'مشاهير القراء', null),
                _filterChip('tafsir', 'تفسير وعلوم القرآن', null),
                _filterChip('ruqyah', 'رقية وأدعية', null),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: _visible.isEmpty
                ? Center(
                    child: Text(
                      'لا توجد إذاعات مطابقة',
                      style: TextStyle(color: dark ? null : _darkText),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: _visible.length,
                    itemBuilder: (BuildContext context, int index) {
                      final _Station station = _visible[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: _stationCard(station, cardColor),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String value, String label, IconData? icon) {
    final bool selected = _filter == value;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        selected: selected,
        showCheckmark: false,
        selectedColor: _dark
            ? null
            : Color.lerp(_countdownBlue, Colors.black, 0.24),
        backgroundColor: _dark ? null : const Color(0xFFFBF6EA),
        side: _dark
            ? null
            : BorderSide(
                color: selected
                    ? Color.lerp(_countdownBlue, Colors.black, 0.24)!
                    : _countdownBlue.withValues(alpha: 0.55),
              ),
        avatar: icon == null
            ? null
            : Icon(
                icon,
                size: 18,
                color: selected
                    ? Colors.white
                    : (_dark ? null : _countdownBlue),
              ),
        label: Text(
          label,
          style: TextStyle(
            color: selected
                ? Colors.white
                : (_dark ? null : _darkText),
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
        onSelected: (_) => setState(() => _filter = value),
      ),
    );
  }

  Widget _stationCard(_Station station, Color cardColor) {
    final bool expanded = _expandedId == station.id;
    return ValueListenableBuilder<String?>(
      valueListenable: QuranAudioService.radioPlayingKey,
      builder: (BuildContext context, String? playingId, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: QuranAudioService.isPaused,
          builder: (BuildContext context, bool paused, _) {
            final bool playing = playingId == station.id && !paused;
            return Container(
              decoration: BoxDecoration(
                color: _dark ? cardColor : null,
                gradient: _dark
                    ? null
                    : LinearGradient(
                        colors: _cardGradient,
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFFD69E1C).withValues(alpha: 0.55),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: expanded
                  ? _expandedContent(station, playing)
                  : _collapsedContent(station, playing),
            );
          },
        );
      },
    );
  }

  Widget _radioIcon({required bool playing, double size = 46}) {
    return _PulsingRadioIcon(playing: playing, size: size);
  }

  Widget _heartButton(_Station station) {
    final bool favorite = _favorites.contains(station.id);
    return IconButton(
      icon: Icon(
        favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        color: favorite ? const Color(0xFFFF8A80) : _cardText,
        size: 22,
      ),
      visualDensity: VisualDensity.compact,
      onPressed: () => unawaited(_toggleFavorite(station.id)),
    );
  }

  Widget _collapsedContent(_Station station, bool playing) {
    return Row(
      children: <Widget>[
        _radioIcon(playing: playing),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                station.name,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: _cardText,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${_categoryLabels[station.category]} - البث المباشر',
                style: TextStyle(fontSize: 12, color: _cardSubText),
              ),
            ],
          ),
        ),
        _heartButton(station),
        ValueListenableBuilder<String?>(
          valueListenable: QuranAudioService.radioLoadingKey,
          builder: (BuildContext context, String? loadingId, _) {
            if (loadingId == station.id) {
              return const SizedBox(
                width: 42,
                height: 42,
                child: Center(
                  child: CircularProgressIndicator(color: Color(0xFFD6AD65)),
                ),
              );
            }
            return IconButton.filled(
              iconSize: 24,
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFFD6AD65),
                foregroundColor: _darkText,
                visualDensity: VisualDensity.compact,
              ),
              icon: Icon(
                playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
              ),
              onPressed: () => unawaited(_play(station)),
            );
          },
        ),
      ],
    );
  }

  Widget _expandedContent(_Station station, bool playing) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _radioIcon(playing: playing, size: 64),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFC62828),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'مباشر الآن',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        station.country,
                        style: TextStyle(color: _cardSubText),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    station.name,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _cardText,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    station.description,
                    style: TextStyle(fontSize: 12.5, color: _cardSubText),
                  ),
                ],
              ),
            ),
            _heartButton(station),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            // زرار الخروج خالص والرجوع لقائمة إذاعات القرآن.
            IconButton(
              tooltip: 'إنهاء والرجوع للقائمة',
              icon: const Icon(Icons.stop_rounded, color: Colors.white),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black38,
                shape: const CircleBorder(),
              ),
              onPressed: () => unawaited(_exitExpanded()),
            ),
            const SizedBox(width: 10),
            IconButton.filled(
              iconSize: 30,
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFFD6AD65),
                foregroundColor: _darkText,
              ),
              icon: Icon(
                playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
              ),
              onPressed: () => unawaited(_togglePlayPause(station)),
            ),
            const SizedBox(width: 10),
            Icon(Icons.volume_up_rounded, size: 20, color: _cardText),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: const Color(0xFFF2C230),
                  thumbColor: const Color(0xFFF2C230),
                ),
                child: Slider(
                  value: _volume,
                  onChanged: (double v) {
                    setState(() => _volume = v);
                    unawaited(QuranAudioService.setVolume(v));
                  },
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// أيقونة راديو في دايرة ذهبية بتتحرك zoom in/out أثناء التشغيل.
class _PulsingRadioIcon extends StatefulWidget {
  const _PulsingRadioIcon({required this.playing, required this.size});

  final bool playing;
  final double size;

  @override
  State<_PulsingRadioIcon> createState() => _PulsingRadioIconState();
}

class _PulsingRadioIconState extends State<_PulsingRadioIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.playing) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_PulsingRadioIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.playing && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        final double scale = 1 + (_controller.value * 0.12);
        return Transform.scale(scale: scale, child: child);
      },
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFFD6AD65).withValues(alpha: 0.22),
          border: Border.all(color: const Color(0xFFD6AD65), width: 2),
        ),
        child: Icon(
          Icons.radio_rounded,
          size: widget.size * 0.52,
          color: const Color(0xFFD6AD65),
        ),
      ),
    );
  }
}
