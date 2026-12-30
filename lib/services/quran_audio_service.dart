import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// تلاوة واحدة لقارئ (مرتل أو مجود) من mp3quran API v4.
class QuranRecitation {
  const QuranRecitation({
    required this.code,
    required this.style,
    required this.audioBase,
    required this.filePattern,
  });

  final String code;
  final String style;
  final String audioBase;
  final String filePattern;

  String surahUrl(int surah) {
    final String padded = surah.toString().padLeft(3, '0');
    return '$audioBase${filePattern.replaceAll('{surah:03d}', padded)}';
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'code': code,
    'style': style,
    'audioBase': audioBase,
    'filePattern': filePattern,
  };

  factory QuranRecitation.fromJson(Map<String, dynamic> json) {
    return QuranRecitation(
      code: json['code'] as String,
      style: json['style'] as String,
      audioBase: json['audioBase'] as String,
      filePattern: json['filePattern'] as String,
    );
  }
}

/// قارئ بتلاوتيه المرتلة والمجودة إن وجدتا.
class QuranReciter {
  const QuranReciter({
    required this.code,
    required this.nameAr,
    required this.nameLatin,
    this.murattal,
    this.mujawwad,
  });

  final String code;
  final String nameAr;
  final String nameLatin;
  final QuranRecitation? murattal;
  final QuranRecitation? mujawwad;

  QuranRecitation? recitationFor(String style) =>
      style == 'mujawwad' ? mujawwad : murattal;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'code': code,
    'nameAr': nameAr,
    'nameLatin': nameLatin,
    'murattal': murattal?.toJson(),
    'mujawwad': mujawwad?.toJson(),
  };

  factory QuranReciter.fromJson(Map<String, dynamic> json) {
    QuranRecitation? parse(Object? value) => value == null
        ? null
        : QuranRecitation.fromJson(
            Map<String, dynamic>.from(value as Map<dynamic, dynamic>),
          );
    return QuranReciter(
      code: json['code'] as String,
      nameAr: json['nameAr'] as String,
      nameLatin: json['nameLatin'] as String? ?? '',
      murattal: parse(json['murattal']),
      mujawwad: parse(json['mujawwad']),
    );
  }
}

/// خدمة الصوتيات: جلب القراء من mp3quran API v4 (بدون مفتاح)،
/// التشغيل بثًا عبر الإنترنت، والتحميل للاستماع بدون إنترنت.
abstract final class QuranAudioService {
  static const String _apiBase = 'https://api.mp3quran.net/v4';
  static const String _cacheKey = 'quran_audio_reciters_cache_v2';
  static const String _defaultReciterKey = 'quran_audio_default_reciter';

  /// القراء المطلوبون بترتيب العرض، عبد الباسط عبد الصمد أولهم وافتراضي.
  static const List<String> _desiredQueries = <String>[
    'abdulbasit abdulsamad',
    'mahmoud husary',
    'muhammad minshawi',
    'mahmoud banna',
    'saud shuraim',
    'sudais',
    'alafasy',
    'shatri',
    'ajmy',
    'ali jaber',
    'fares abbad',
    'ghamdi',
    'hani rifai',
    'hudhaify',
    'muaiqly',
    'dossary',
  ];

  static final AudioPlayer _player = AudioPlayer();

  /// مفتاح التشغيل الحالي «كود التلاوة/رقم السورة» أو null.
  static final ValueNotifier<String?> playingKey = ValueNotifier<String?>(
    null,
  );

  /// مفتاح التحميل/التجهيز الحالي أو null.
  static final ValueNotifier<String?> loadingKey = ValueNotifier<String?>(
    null,
  );

  static bool _listenerReady = false;

  /// قناة الخدمة الأمامية الأصلية: من غيرها النظام بيقتل عملية
  /// التطبيق بعد قفل الشاشة، فتقف التلاوة ويرجع للصفحة الرئيسية.
  static const MethodChannel _recitationChannel = MethodChannel(
    'rafiq_al_darb/recitation',
  );
  static String _lastTitle = 'تلاوة القرآن الكريم';
  static String _lastText = '';

  static Future<void> _startForegroundService() async {
    try {
      await _recitationChannel.invokeMethod<void>(
        'startRecitationService',
        <String, String>{'title': _lastTitle, 'text': _lastText},
      );
    } catch (_) {
      // الخدمة حماية للتشغيل في الخلفية؛ فشلها لا يمنع التشغيل نفسه.
    }
  }

  static Future<void> _stopForegroundService() async {
    try {
      await _recitationChannel.invokeMethod<void>('stopRecitationService');
    } catch (_) {
      // تجاهل: الإيقاف نفسه أهم من إشعار الخدمة.
    }
  }

  /// حالة شريط الصوت: إيقاف مؤقت وتكرار وسرعة ومؤقت إيقاف التلاوة.
  static final ValueNotifier<bool> isPaused = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> repeatEnabled = ValueNotifier<bool>(false);
  static final ValueNotifier<double> speed = ValueNotifier<double>(1);
  static final ValueNotifier<String?> sleepTimerLabel =
      ValueNotifier<String?>(null);
  static Timer? _sleepTimer;
  static bool _stopAtSurahEnd = false;

  /// الصوتيات اتوقفت مؤقتًا عشان الأذان، وترجع بعده لوحدها.
  static bool _pausedForAdhan = false;

  static String keyFor(QuranRecitation recitation, int surah) =>
      '${recitation.code}/$surah';

  static void _ensureListener() {
    if (_listenerReady) return;
    _listenerReady = true;
    // زرار إيقاف إشعار الخدمة الأمامية.
    _recitationChannel.setMethodCallHandler((MethodCall call) async {
      if (call.method == 'stopRequested') {
        await stop();
      } else if (call.method == 'pauseForAdhan') {
        await _pauseForAdhan();
      } else if (call.method == 'resumeAfterAdhan') {
        await _resumeAfterAdhan();
      }
    });
    _player.playerStateStream.listen((PlayerState state) {
      if (state.processingState == ProcessingState.completed) {
        playingKey.value = null;
        isPaused.value = false;
        unawaited(_stopForegroundService());
        if (_stopAtSurahEnd) {
          _stopAtSurahEnd = false;
          sleepTimerLabel.value = null;
          unawaited(_player.setLoopMode(LoopMode.off));
          repeatEnabled.value = false;
        }
      }
    });
  }

  /// القراء من الكاش المحلي إن وجد، وإلا قائمة فارغة.
  static Future<List<QuranReciter>> cachedReciters() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return const <QuranReciter>[];
      final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
      return <QuranReciter>[
        for (final dynamic item in list)
          QuranReciter.fromJson(
            Map<String, dynamic>.from(item as Map<dynamic, dynamic>),
          ),
      ];
    } catch (_) {
      return const <QuranReciter>[];
    }
  }

  /// جلب القراء المطلوبين من API وتحديث الكاش المحلي.
  /// فشل طلب جزئي أو حجب المصدر لا يمسح القائمة المحفوظة: النتيجة
  /// دمج الجديد فوق الكاش، فالقائمة المحفوظة تفضل ظاهرة وشغالة.
  static Future<List<QuranReciter>> fetchReciters({
    void Function(List<QuranReciter> partial)? onPartial,
  }) async {
    final List<QuranReciter> cached = await cachedReciters();
    final Map<String, QuranReciter> byCode = <String, QuranReciter>{
      for (final QuranReciter r in cached) r.code: r,
    };
    final List<String> order = <String>[
      for (final QuranReciter r in cached) r.code,
    ];
    // القراء الجدد بترتيبهم المطلوب في العرض، مهما كان ترتيب وصولهم.
    final Map<int, QuranReciter> arrived = <int, QuranReciter>{};
    List<QuranReciter> snapshot() {
      final List<String> codes = <String>[...order];
      final List<int> indexes = arrived.keys.toList()..sort();
      for (final int index in indexes) {
        final String code = arrived[index]!.code;
        if (!codes.contains(code)) codes.add(code);
      }
      order
        ..clear()
        ..addAll(codes);
      return <QuranReciter>[for (final String code in codes) byCode[code]!];
    }

    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10)
      ..maxConnectionsPerHost = 8;
    int fetched = 0;
    try {
      // الجلب بالتوازي بدل التسلسل: كان 16 قارئًا × طلبين ورا بعض،
      // فالقائمة بتاخد وقت طويل. دلوقتي كل قارئ يوصل يظهر فورًا
      // عبر onPartial، والدمج فوق الكاش زي ما هو من غير ما القائمة
      // تقصر أبدًا.
      await Future.wait<void>(<Future<void>>[
        for (int i = 0; i < _desiredQueries.length; i++)
          () async {
            QuranReciter? reciter;
            try {
              reciter = await _fetchReciter(client, _desiredQueries[i]);
            } catch (_) {
              reciter = null;
            }
            if (reciter == null ||
                (reciter.murattal == null && reciter.mujawwad == null)) {
              return;
            }
            fetched++;
            arrived[i] = reciter;
            byCode[reciter.code] = reciter;
            onPartial?.call(snapshot());
          }(),
      ]);
    } finally {
      client.close(force: true);
    }
    snapshot();
    final List<QuranReciter> result = <QuranReciter>[
      for (final String code in order) byCode[code]!,
    ];
    if (fetched > 0 && result.isNotEmpty) {
      try {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          _cacheKey,
          jsonEncode(<Map<String, dynamic>>[
            for (final QuranReciter r in result) r.toJson(),
          ]),
        );
      } catch (_) {
        // فشل حفظ الكاش لا يمنع استخدام القائمة الحالية.
      }
    }
    return result;
  }

  static Future<QuranReciter?> _fetchReciter(
    HttpClient client,
    String query,
  ) async {
    final Map<String, dynamic>? search = await _getJson(
      client,
      '$_apiBase/reciters?q=${Uri.encodeQueryComponent(query)}&limit=5',
    );
    final List<dynamic> found =
        (search?['data'] as List<dynamic>?) ?? const <dynamic>[];
    if (found.isEmpty) return null;
    final Map<String, dynamic> first = Map<String, dynamic>.from(
      found.first as Map<dynamic, dynamic>,
    );
    final String code = first['code'] as String;

    final Map<String, dynamic>? recitationsJson = await _getJson(
      client,
      '$_apiBase/recitations?reciter=${Uri.encodeQueryComponent(code)}&all=true',
    );
    final List<dynamic> recitations =
        (recitationsJson?['data'] as List<dynamic>?) ?? const <dynamic>[];

    QuranRecitation? pick(String style) {
      Map<String, dynamic>? best;
      int bestScore = -1;
      for (final dynamic item in recitations) {
        final Map<String, dynamic> recitation = Map<String, dynamic>.from(
          item as Map<dynamic, dynamic>,
        );
        if (recitation['style'] != style) continue;
        int score = 0;
        final List<dynamic> riwayahs =
            (recitation['riwayahs'] as List<dynamic>?) ?? const <dynamic>[];
        final bool isHafs = riwayahs.any((dynamic r) {
          return (r as Map<dynamic, dynamic>)['code'] == 'hafs_an_asim';
        });
        if (isHafs) score += 2;
        final Map<dynamic, dynamic>? coverage =
            recitation['coverage'] as Map<dynamic, dynamic>?;
        if (coverage?['complete'] == true) score += 1;
        if (score > bestScore) {
          bestScore = score;
          best = recitation;
        }
      }
      if (best == null) return null;
      final Map<dynamic, dynamic>? audio =
          best['audio'] as Map<dynamic, dynamic>?;
      final Map<dynamic, dynamic>? files =
          audio?['files'] as Map<dynamic, dynamic>?;
      final String? base = audio?['base'] as String?;
      final String? pattern = files?['original'] as String?;
      if (base == null || pattern == null) return null;
      return QuranRecitation(
        code: best['code'] as String,
        style: style,
        audioBase: base,
        filePattern: pattern,
      );
    }

    return QuranReciter(
      code: code,
      nameAr: first['name'] as String? ?? code,
      nameLatin: first['name_latin'] as String? ?? '',
      murattal: pick('murattal'),
      mujawwad: pick('mujawwad'),
    );
  }

  static Future<Map<String, dynamic>?> _getJson(
    HttpClient client,
    String url,
  ) async {
    try {
      final HttpClientRequest request = await client
          .getUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 10));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final HttpClientResponse response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      if (response.statusCode != 200) {
        await response.drain<void>();
        return null;
      }
      final String body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 15));
      return Map<String, dynamic>.from(
        jsonDecode(body) as Map<dynamic, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<String?> defaultReciterCode() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(_defaultReciterKey);
  }

  static Future<void> setDefaultReciterCode(String code) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_defaultReciterKey, code);
  }

  static Future<File> _surahFile(
    QuranRecitation recitation,
    int surah,
  ) async {
    final Directory docs = await getApplicationDocumentsDirectory();
    final String safeCode = recitation.code.replaceAll('/', '_');
    final Directory dir = Directory('${docs.path}/quran_audio/$safeCode');
    return File('${dir.path}/${surah.toString().padLeft(3, '0')}.mp3');
  }

  static Future<bool> isDownloaded(
    QuranRecitation recitation,
    int surah,
  ) async {
    final File file = await _surahFile(recitation, surah);
    return file.existsSync() && file.lengthSync() > 0;
  }

  /// تشغيل السورة: من الملف المحمّل إن وجد، وإلا بثًا عبر الإنترنت.
  /// [title] و[text] بيظهروا في إشعار الخدمة الأمامية.
  static Future<void> play(
    QuranRecitation recitation,
    int surah, {
    String? title,
    String? text,
  }) async {
    _ensureListener();
    _lastTitle = title ?? 'تلاوة القرآن الكريم';
    _lastText = text ?? '';
    final String key = keyFor(recitation, surah);
    loadingKey.value = key;
    try {
      final File file = await _surahFile(recitation, surah);
      if (file.existsSync() && file.lengthSync() > 0) {
        await _player.setFilePath(file.path);
      } else {
        await _player.setUrl(recitation.surahUrl(surah));
      }
      playingKey.value = key;
      radioPlayingKey.value = null;
      _lastRadioKey = null;
      _lastRadioUrl = null;
      isPaused.value = false;
      // الخدمة الأمامية قبل التشغيل عشان التلاوة تكمل والشاشة مقفولة
      // والعملية ما تتقتلش فيرجع التطبيق للرئيسية.
      await _startForegroundService();
      if (loadingKey.value == key) loadingKey.value = null;
      // play() في just_audio لا تكتمل إلا بانتهاء التشغيل، فلا ننتظرها
      // حتى لا تظل دايرة التحميل ظاهرة ويظهر زر الإيقاف فورًا.
      unawaited(_player.play());
    } catch (_) {
      if (loadingKey.value == key) loadingKey.value = null;
      if (playingKey.value == key) playingKey.value = null;
      unawaited(_stopForegroundService());
      rethrow;
    }
  }

  /// مفتاح إذاعة البث المباشر الشغالة حاليًا أو null.
  static final ValueNotifier<String?> radioPlayingKey =
      ValueNotifier<String?>(null);

  /// مفتاح إذاعة البث اللي لسه بتحمّل أو null.
  static final ValueNotifier<String?> radioLoadingKey =
      ValueNotifier<String?>(null);

  static String? _lastRadioKey;
  static String? _lastRadioUrl;

  /// روابط RadioJar (القاهرة ومكة) بتحوّل من https إلى http عادي،
  /// وأندرويد بيحجب الـhttp فالتشغيل يفشل رغم إن البث شغال.
  /// نفك التحويل بنفسنا ونحوّل الرابط النهائي لـhttps قبل التشغيل؛
  /// اتأكدنا عمليًا إن نفس الرابط النهائي بيرد صوتًا بـhttps.
  static Future<String> _resolveStreamUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!uri.host.endsWith('radiojar.com')) return url;
    final HttpClient client = HttpClient();
    try {
      final HttpClientRequest request = await client
          .getUrl(uri)
          .timeout(const Duration(seconds: 10));
      request.followRedirects = false;
      final HttpClientResponse response = await request.close().timeout(
        const Duration(seconds: 10),
      );
      final String? location = response.headers.value(
        HttpHeaders.locationHeader,
      );
      await response.drain<void>().timeout(const Duration(seconds: 5));
      if (location == null || location.isEmpty) return url;
      final Uri target = uri.resolve(location);
      return target.replace(scheme: 'https').toString();
    } catch (_) {
      return url;
    } finally {
      client.close(force: true);
    }
  }

  /// تشغيل بث إذاعي مباشر بنفس المشغل والخدمة الأمامية،
  /// فيكمل والشاشة مقفولة زي التلاوات.
  static Future<void> playRadio(
    String key,
    String url, {
    required String title,
    required String text,
  }) async {
    _ensureListener();
    _lastTitle = title;
    _lastText = text;
    _lastRadioKey = key;
    _lastRadioUrl = url;
    radioLoadingKey.value = key;
    try {
      await _player.setUrl(await _resolveStreamUrl(url));
      playingKey.value = null;
      radioPlayingKey.value = key;
      isPaused.value = false;
      await _startForegroundService();
      if (radioLoadingKey.value == key) radioLoadingKey.value = null;
      unawaited(_player.play());
    } catch (_) {
      if (radioLoadingKey.value == key) radioLoadingKey.value = null;
      if (radioPlayingKey.value == key) radioPlayingKey.value = null;
      unawaited(_stopForegroundService());
      rethrow;
    }
  }

  /// وقت الأذان: الصوتيات الشغالة (إذاعة أو تلاوة) تقف
  /// مؤقتًا بدل ما تشتغل فوق الأذان، وترجع بعده لوحدها.
  /// الخدمة الأمامية تفضل شغالة عشان زرار إيقاف الإشعار
  /// يفضل شغال والعملية ما تتقتلش والشاشة مقفولة.
  static Future<void> _pauseForAdhan() async {
    if (!_player.playing || isPaused.value) return;
    _pausedForAdhan = true;
    await _player.pause();
    isPaused.value = true;
  }

  static Future<void> _resumeAfterAdhan() async {
    if (!_pausedForAdhan) return;
    _pausedForAdhan = false;
    await resume();
  }

  /// مستوى صوت المشغل 0..1 (شريط صوت الإذاعات).
  static Future<void> setVolume(double value) => _player.setVolume(value);

  static Future<void> stop() async {
    _pausedForAdhan = false;
    playingKey.value = null;
    radioPlayingKey.value = null;
    radioLoadingKey.value = null;
    loadingKey.value = null;
    isPaused.value = false;
    cancelSleepTimer();
    await _player.stop();
    await _stopForegroundService();
  }

  static Future<void> pause() async {
    // إيقاف يدوي من المستخدم: ما ترجعش لوحدها بعد الأذان.
    _pausedForAdhan = false;
    await _player.pause();
    isPaused.value = true;
    // إيقاف مؤقت: نقفل الخدمة وقفل الإيقاظ توفيرًا للبطارية،
    // والاستئناف بيشغلها تاني.
    await _stopForegroundService();
  }

  static Future<void> resume() async {
    _pausedForAdhan = false;
    // البث المباشر بعد إيقاف مؤقت طويل رابط جلسته ممكن ينتهي،
    // فنعيد تشغيل الإذاعة من رابطها الأصلي بتحويل جديد.
    final String? radioKey = _lastRadioKey;
    final String? radioUrl = _lastRadioUrl;
    if (radioPlayingKey.value != null &&
        radioKey != null &&
        radioUrl != null) {
      await playRadio(
        radioKey,
        radioUrl,
        title: _lastTitle,
        text: _lastText,
      );
      return;
    }
    isPaused.value = false;
    await _startForegroundService();
    unawaited(_player.play());
  }

  static Future<void> seekBy(Duration delta) async {
    Duration target = _player.position + delta;
    if (target < Duration.zero) target = Duration.zero;
    final Duration? total = _player.duration;
    if (total != null && target > total) target = total;
    await _player.seek(target);
  }

  static Future<void> setRepeat(bool enabled) async {
    repeatEnabled.value = enabled;
    await _player.setLoopMode(enabled ? LoopMode.one : LoopMode.off);
  }

  static Future<void> setSpeed(double value) async {
    speed.value = value;
    await _player.setSpeed(value);
  }

  /// مؤقت إيقاف التلاوة: مدة محددة، أو null مع endOfSurah لنهاية السورة.
  static void setSleepTimer(Duration? duration, {required String label}) {
    cancelSleepTimer();
    sleepTimerLabel.value = label;
    if (duration == null) {
      _stopAtSurahEnd = true;
      if (repeatEnabled.value) unawaited(setRepeat(false));
      return;
    }
    _sleepTimer = Timer(duration, () {
      sleepTimerLabel.value = null;
      unawaited(stop());
    });
  }

  static void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _stopAtSurahEnd = false;
    sleepTimerLabel.value = null;
  }

  /// تحميل ملف السورة للاستماع بدون إنترنت، مع نسبة التقدم 0..1.
  static Future<void> download(
    QuranRecitation recitation,
    int surah, {
    void Function(double? progress)? onProgress,
  }) async {
    final File file = await _surahFile(recitation, surah);
    await file.parent.create(recursive: true);
    final File part = File('${file.path}.part');
    final HttpClient client = HttpClient();
    try {
      final HttpClientRequest request = await client.getUrl(
        Uri.parse(recitation.surahUrl(surah)),
      );
      final HttpClientResponse response = await request.close();
      if (response.statusCode != 200) {
        await response.drain<void>();
        throw HttpException('HTTP ${response.statusCode}');
      }
      final int total = response.contentLength;
      int received = 0;
      final IOSink sink = part.openWrite();
      try {
        await for (final List<int> chunk in response) {
          sink.add(chunk);
          received += chunk.length;
          onProgress?.call(total > 0 ? received / total : null);
        }
      } finally {
        await sink.close();
      }
      if (file.existsSync()) await file.delete();
      await part.rename(file.path);
    } catch (_) {
      if (part.existsSync()) await part.delete();
      rethrow;
    } finally {
      client.close(force: true);
    }
  }
}
