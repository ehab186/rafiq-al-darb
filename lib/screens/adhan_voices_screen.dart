import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../l10n/app_strings.dart';
import '../models/adhan_voice.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';

/// شاشة «اختر صوت الأذان»: مربع لكل مؤذن، استماع للأذان كاملًا،
/// واختيار المربع يجعله صوت الأذان المختار ويُحفظ.
class AdhanVoicesScreen extends StatefulWidget {
  const AdhanVoicesScreen({super.key});

  @override
  State<AdhanVoicesScreen> createState() => _AdhanVoicesScreenState();
}

class _AdhanVoicesScreenState extends State<AdhanVoicesScreen> {
  final AudioPlayer _player = AudioPlayer();
  final TextEditingController _searchController = TextEditingController();
  StreamSubscription<PlayerState>? _playerSub;
  String? _playingId;
  String? _loadingId;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _playerSub = _player.playerStateStream.listen((PlayerState state) {
      if (!mounted) {
        return;
      }
      if (state.processingState == ProcessingState.completed) {
        setState(() {
          _playingId = null;
          _loadingId = null;
        });
      }
    });
  }

  @override
  void dispose() {
    _playerSub?.cancel();
    _player.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _togglePlay(AdhanVoice voice, bool isArabic) async {
    if (_playingId == voice.id || _loadingId == voice.id) {
      await _player.stop();
      if (mounted) {
        setState(() {
          _playingId = null;
          _loadingId = null;
        });
      }
      return;
    }
    setState(() {
      _loadingId = voice.id;
      _playingId = null;
    });
    try {
      await _player.stop();
      await _player.setAsset(voice.asset);
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingId = null;
        _playingId = voice.id;
      });
      // play() لا يكتمل إلا بانتهاء التشغيل، فلا ننتظره هنا حتى يظهر
      // زر الإيقاف فورًا أثناء الاستماع.
      unawaited(_player.play());
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingId = null;
        _playingId = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تعذر تشغيل هذا الصوت الآن'
                : 'Could not play this voice now',
          ),
        ),
      );
    }
  }

  void _select(AppState state, AdhanVoice voice) {
    state.updateAdhanSetting('voiceId', voice.id);
    state.updateAdhanSetting('allMuezzin', AdhanVoices.indexOfId(voice.id));
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isArabic = strings.isArabic;
    final String selectedId = AdhanVoices.byId(
      state.adhanSettings['voiceId'] is String
          ? state.adhanSettings['voiceId'] as String
          : null,
    ).id;
    final String query = _query.trim().toLowerCase();
    final List<AdhanVoice> voices = AdhanVoices.all
        .where(
          (AdhanVoice voice) =>
              query.isEmpty ||
              voice.nameAr.contains(_query.trim()) ||
              voice.nameEn.toLowerCase().contains(query),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(isArabic ? 'اختر صوت الأذان' : 'Choose adhan voice'),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (String value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: isArabic ? 'ابحث عن مؤذن' : 'Search muezzin',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          Expanded(
            child: voices.isEmpty
                ? Center(
                    child: Text(
                      isArabic
                          ? 'لا يوجد مؤذن بهذا الاسم'
                          : 'No muezzin with this name',
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.35,
                        ),
                    itemCount: voices.length,
                    itemBuilder: (BuildContext context, int index) {
                      final AdhanVoice voice = voices[index];
                      final bool selected = voice.id == selectedId;
                      final bool playing = _playingId == voice.id;
                      final bool loading = _loadingId == voice.id;
                      return Material(
                        color: colors.surfaceContainer,
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => _select(state, voice),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: selected
                                    ? colors.primary
                                    : AppColors.gold.withAlpha(90),
                                width: selected ? 2.2 : 1,
                              ),
                            ),
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Icon(
                                      selected
                                          ? Icons.check_circle_rounded
                                          : Icons.campaign_rounded,
                                      color: colors.primary,
                                      size: 22,
                                    ),
                                    const Spacer(),
                                    if (voice.isFajr)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colors.primary.withAlpha(30),
                                          borderRadius: BorderRadius.circular(
                                            99,
                                          ),
                                        ),
                                        child: Text(
                                          isArabic ? 'فجر' : 'Fajr',
                                          style: TextStyle(
                                            color: colors.primary,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Expanded(
                                  child: Text(
                                    isArabic ? voice.nameAr : voice.nameEn,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: colors.onSurface,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                                FilledButton.icon(
                                  onPressed: () => _togglePlay(voice, isArabic),
                                  icon: loading
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.4,
                                          ),
                                        )
                                      : Icon(
                                          playing
                                              ? Icons.stop_rounded
                                              : Icons.play_arrow_rounded,
                                        ),
                                  label: Text(
                                    playing || loading
                                        ? (isArabic ? 'إيقاف' : 'Stop')
                                        : (isArabic ? 'استماع' : 'Listen'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
