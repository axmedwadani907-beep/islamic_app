import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:share_plus/share_plus.dart';

import '../data/islamic_data.dart';
import '../models/islamic_models.dart';
import '../services/database_service.dart';
import '../services/quran_audio_service.dart';
import '../services/quran_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class SurahDetailPage extends StatefulWidget {
  final SurahInfo surah;
  final int initialAyah;
  final bool autoPlayInitial;

  const SurahDetailPage({
    super.key,
    required this.surah,
    this.initialAyah = 1,
    this.autoPlayInitial = false,
  });

  @override
  State<SurahDetailPage> createState() => _SurahDetailPageState();
}

class _SurahDetailPageState extends State<SurahDetailPage> {
  late Future<List<AyahItem>> _future;
  late double _fontSize;
  late bool _showTranslation;
  late String _edition;

  List<AyahItem> _ayahs = [];
  int _activeAyahIndex = 0;
  bool _isPlaying = false;
  bool _downloadingAudio = false;
  bool _audioOfflineReady = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  Set<int> _bookmarkedAyahs = {};

  final ScrollController _scroll = ScrollController();
  final GlobalKey _activeKey = GlobalKey();
  bool _didInitialScroll = false;
  bool _didAutoPlayInitial = false;

  /// Opens the surah at the saved ayah (previously it always started at the top).
  void _scheduleInitialScroll(int itemIndex) {
    if (_didInitialScroll) return;
    _didInitialScroll = true;
    if (itemIndex <= 1) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo(
        (itemIndex * 190.0).clamp(0.0, _scroll.position.maxScrollExtent),
      );
      for (var i = 0; i < 5; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 80));
        if (!mounted) return;
        final ctx = _activeKey.currentContext;
        if (ctx != null && ctx.mounted) {
          await Scrollable.ensureVisible(
            ctx,
            alignment: 0.1,
            duration: const Duration(milliseconds: 200),
          );
          return;
        }
      }
    });
  }

  StreamSubscription<PlayerState>? _playerSub;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration?>? _durSub;

  @override
  void initState() {
    super.initState();
    _fontSize = StorageService.instance.quranFontSize;
    _showTranslation = StorageService.instance.showQuranTranslation;
    _edition = StorageService.instance.quranTranslationEdition;
    _activeAyahIndex =
        (widget.initialAyah - 1).clamp(0, widget.surah.ayahs - 1);
    _loadSurah();
    _loadBookmarks();
    _checkAudioOffline();
    _bindAudioStreams();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _playerSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    QuranAudioService.instance.player.stop();
    super.dispose();
  }

  void _bindAudioStreams() {
    final audio = QuranAudioService.instance;
    _posSub = audio.player.positionStream.listen((pos) {
      if (mounted) setState(() => _position = pos);
    });
    _durSub = audio.player.durationStream.listen((dur) {
      if (mounted && dur != null) setState(() => _duration = dur);
    });
    _playerSub = audio.player.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() => _isPlaying = state.playing);
      if (state.processingState == ProcessingState.completed) {
        _handleAyahCompleted();
      }
    });
  }

  Future<void> _handleAyahCompleted() async {
    final audio = QuranAudioService.instance;
    if (_ayahs.isEmpty) return;

    if (audio.repeatAyah) {
      return; // QuranAudioService owns single-Ayah repeats.
    } else if (_activeAyahIndex + 1 < _ayahs.length) {
      await _playIndex(_activeAyahIndex + 1);
    } else if (audio.repeatSurah) {
      await _playIndex(0);
    } else {
      setState(() => _isPlaying = false);
    }
  }

  void _loadSurah() {
    _future = QuranService.instance
        .fetchSurah(widget.surah.number, editionOverride: _edition)
        .then((items) {
      _ayahs = items;
      if (widget.autoPlayInitial && !_didAutoPlayInitial) {
        _didAutoPlayInitial = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _playIndex(_activeAyahIndex);
        });
      }
      return items;
    });
  }

  Future<void> _loadBookmarks() async {
    final bms = await DatabaseService.instance.getBookmarks();
    if (!mounted) return;
    setState(() {
      _bookmarkedAyahs = bms
          .where((e) => e['surah_number'] == widget.surah.number)
          .map((e) => e['ayah_number'] as int)
          .toSet();
    });
  }

  Future<void> _checkAudioOffline() async {
    final ready = await QuranAudioService.instance.isSurahAudioDownloaded(
      widget.surah.number,
      widget.surah.ayahs,
      qariId: StorageService.instance.selectedQari,
    );
    if (mounted) setState(() => _audioOfflineReady = ready);
  }

  Future<void> _playIndex(int index) async {
    if (_ayahs.isEmpty || index < 0 || index >= _ayahs.length) return;
    final ayah = _ayahs[index];
    setState(() => _activeAyahIndex = index);
    await StorageService.instance.setLastReadSurah(widget.surah.number);
    await StorageService.instance.setLastReadAyah(ayah.numberInSurah);
    if (ayah.page > 0) {
      await StorageService.instance.setLastReadPage(ayah.page);
    }
    if (index + 1 < _ayahs.length) {
      unawaited(QuranAudioService.instance.prefetchAyah(
        surahNumber: widget.surah.number,
        ayah: _ayahs[index + 1],
      ));
    }
    try {
      await QuranAudioService.instance.playAyah(
        surahNumber: widget.surah.number,
        ayah: ayah,
      );
    } catch (e) {
      if (!mounted) return;
      final msg =
          e is QuranAudioException ? e.message : 'Codka lama shidi karin: $e';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Future<void> _showAyahActions(int index, AyahItem ayah) async {
    final isBookmarked = _bookmarkedAyahs.contains(ayah.numberInSurah);
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  '${widget.surah.name} (${widget.surah.number}:${ayah.numberInSurah})',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: ayah.page > 0
                    ? Text('Bogga ${ayah.page} • Juz ${ayah.juz}')
                    : null,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.play_arrow_rounded, color: emerald),
                title: const Text('Dhageyso Aayadda (Play Ayah)'),
                onTap: () {
                  Navigator.pop(ctx);
                  _playIndex(index);
                },
              ),
              ListTile(
                leading: Icon(
                  isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: gold,
                ),
                title: Text(isBookmarked
                    ? 'Ka saar Caloomadaha'
                    : 'Ku dar Caloomadaha (Bookmark)'),
                onTap: () {
                  Navigator.pop(ctx);
                  _toggleBookmark(ayah);
                },
              ),
              ListTile(
                leading: const Icon(Icons.share_rounded),
                title: const Text('La Wadaag (Share Ayah)'),
                onTap: () {
                  Navigator.pop(ctx);
                  Share.share(
                    '${ayah.arabic}\n\n${ayah.somali}\n\n— ${widget.surah.name} (${widget.surah.number}:${ayah.numberInSurah}) | JABRA Islamic App',
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.translate_rounded),
                title: Text(_showTranslation
                    ? 'Qari Turjumaadda'
                    : 'Muuji Turjumaadda'),
                onTap: () async {
                  Navigator.pop(ctx);
                  setState(() => _showTranslation = !_showTranslation);
                  await StorageService.instance
                      .setShowQuranTranslation(_showTranslation);
                },
              ),
              ListTile(
                leading: const Icon(Icons.menu_book_rounded),
                title: const Text('Tafsiirka (Al-Muyassar)'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showTafsir(ayah);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openAdjacentSurah(int delta) {
    final nextNum = widget.surah.number + delta;
    if (nextNum < 1 || nextNum > 114) return;
    final nextSurah = surahList.firstWhere((s) => s.number == nextNum);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => SurahDetailPage(surah: nextSurah)),
    );
  }

  Future<void> _showSurahInfo() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.surah.number}. ${widget.surah.name} (${widget.surah.arabicName})',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: inkColor(context),
              ),
            ),
            const SizedBox(height: 10),
            Text('Nooca: ${widget.surah.revelationType}'),
            Text('Tirada Aayadaha: ${widget.surah.ayahs}'),
            const SizedBox(height: 10),
            Text(
              'Isha Qoraalka Carabiga: ${QuranService.arabicAttribution}',
              style: TextStyle(fontSize: 12, color: subColor(context)),
            ),
            Text(
              'Turjumaadda: ${QuranService.translationLabel(_edition)}',
              style: TextStyle(fontSize: 12, color: subColor(context)),
            ),
            Text(
              'Tafsiirka: ${QuranService.tafsirAttribution}',
              style: TextStyle(fontSize: 12, color: subColor(context)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showTafsir(AyahItem ayah) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        builder: (ctx, scroll) => Padding(
          padding: const EdgeInsets.all(20),
          child: FutureBuilder<String>(
            future: QuranService.instance
                .fetchAyahTafsir(widget.surah.number, ayah.numberInSurah),
            builder: (ctx, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return Center(
                  child: Text(
                    'Tafsiirka lama soo dejin karin. Hubi internet-kaaga.',
                    style: TextStyle(color: inkColor(context)),
                  ),
                );
              }
              return ListView(
                controller: scroll,
                children: [
                  Text(
                    'Tafsiir — ${widget.surah.name} (${widget.surah.number}:${ayah.numberInSurah})',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                      color: inkColor(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    QuranService.tafsirAttribution,
                    style: TextStyle(fontSize: 12, color: accentColor(context)),
                  ),
                  const Divider(height: 20),
                  Text(
                    snap.data ?? '',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontSize: 20,
                      height: 1.8,
                      color: inkColor(context),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _toggleBookmark(AyahItem ayah) async {
    final isSaved = _bookmarkedAyahs.contains(ayah.numberInSurah);
    if (isSaved) {
      await DatabaseService.instance
          .removeBookmark(widget.surah.number, ayah.numberInSurah);
      _loadBookmarks();
      return;
    }

    final controller = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Kaydi ${widget.surah.name}:${ayah.numberInSurah}'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Qoraal gaaban (ikhtiyaari)...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Ka noqo'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Kaydi'),
          ),
        ],
      ),
    );
    if (saved == true) {
      await DatabaseService.instance.upsertBookmark(
        surahNumber: widget.surah.number,
        ayahNumber: ayah.numberInSurah,
        note: controller.text.trim(),
      );
      _loadBookmarks();
    }
  }

  Future<void> _showQariPicker() async {
    final current = StorageService.instance.selectedQari;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          const ListTile(
            title: Text(
              'Dooro Qaariga',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
          for (final q in availableQaris)
            ListTile(
              leading: Icon(
                q.id == current
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: q.id == current ? emerald : null,
              ),
              title: Text(q.name),
              subtitle: Text(q.style),
              onTap: () async {
                await StorageService.instance.setSelectedQari(q.id);
                if (ctx.mounted) Navigator.pop(ctx);
                _checkAudioOffline();
                if (_isPlaying) await _playIndex(_activeAyahIndex);
              },
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final audio = QuranAudioService.instance;
    final showBismillahBanner =
        widget.surah.number != 1 && widget.surah.number != 9;

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.surah.name} (${widget.surah.arabicName})'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline_rounded),
            tooltip: 'Macluumaadka Suuradda',
            onPressed: _showSurahInfo,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.translate_rounded),
            onSelected: (val) {
              if (val == 'toggle') {
                setState(() => _showTranslation = !_showTranslation);
                StorageService.instance
                    .setShowQuranTranslation(_showTranslation);
              } else {
                setState(() {
                  _edition = val;
                  _showTranslation = true;
                  _loadSurah();
                });
                StorageService.instance.setQuranTranslationEdition(val);
                StorageService.instance.setShowQuranTranslation(true);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'toggle',
                child: Text(
                  _showTranslation ? 'Qari Turjumaadda' : 'Muuji Turjumaadda',
                ),
              ),
              const PopupMenuItem(
                value: 'so.abduh',
                child: Text('Soomaali (Cabduhu)'),
              ),
              const PopupMenuItem(
                value: 'en.sahih',
                child: Text('English (Sahih Int.)'),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.text_fields_rounded),
            tooltip: 'Cabbirka qoraalka',
            onPressed: () {
              setState(() {
                _fontSize = _fontSize >= 36 ? 20 : _fontSize + 4;
              });
              StorageService.instance.setQuranFontSize(_fontSize);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: FutureBuilder<List<AyahItem>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.wifi_off_rounded,
                              size: 48, color: subColor(context)),
                          const SizedBox(height: 12),
                          Text(
                            'Suuradda lama soo dejin karin. Hubi internet-kaaga.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: inkColor(context)),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: () => setState(_loadSurah),
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Isku day mar kale'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final ayahs = snapshot.data ?? [];
                _scheduleInitialScroll(
                    _activeAyahIndex + (showBismillahBanner ? 1 : 0));
                return ListView.separated(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                  itemCount: ayahs.length + (showBismillahBanner ? 1 : 0),
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    if (showBismillahBanner && index == 0) {
                      return AppCard(
                        child: Column(
                          children: [
                            const Text(
                              'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                              textDirection: TextDirection.rtl,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: emerald,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${widget.surah.revelationType} • ${widget.surah.ayahs} Aayadood',
                              style: TextStyle(
                                  fontSize: 12, color: subColor(context)),
                            ),
                          ],
                        ),
                      );
                    }

                    final ayahIdx = showBismillahBanner ? index - 1 : index;
                    final a = ayahs[ayahIdx];
                    final isCurrent = ayahIdx == _activeAyahIndex;
                    final isBookmarked =
                        _bookmarkedAyahs.contains(a.numberInSurah);

                    return Container(
                      key: isCurrent ? _activeKey : null,
                      decoration: isCurrent
                          ? BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: gold, width: 1.5),
                            )
                          : null,
                      child: AppCard(
                        onLongPress: () => _showAyahActions(ayahIdx, a),
                        onTap: () {
                          StorageService.instance
                              .setLastReadSurah(widget.surah.number);
                          StorageService.instance
                              .setLastReadAyah(a.numberInSurah);
                          setState(() => _activeAyahIndex = ayahIdx);
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: gold.withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '${widget.surah.number}:${a.numberInSurah}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: inkColor(context),
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    isCurrent && _isPlaying
                                        ? Icons.pause_circle_filled_rounded
                                        : Icons.play_circle_outline_rounded,
                                    color: accentColor(context),
                                  ),
                                  onPressed: () {
                                    if (isCurrent && _isPlaying) {
                                      audio.player.pause();
                                    } else {
                                      _playIndex(ayahIdx);
                                    }
                                  },
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    isBookmarked
                                        ? Icons.bookmark_rounded
                                        : Icons.bookmark_border_rounded,
                                    color:
                                        isBookmarked ? gold : subColor(context),
                                  ),
                                  onPressed: () => _toggleBookmark(a),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    Icons.menu_book_rounded,
                                    size: 20,
                                    color: subColor(context),
                                  ),
                                  tooltip: 'Tafsiir',
                                  onPressed: () => _showTafsir(a),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    Icons.copy_rounded,
                                    size: 18,
                                    color: subColor(context),
                                  ),
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(
                                          text: '${a.arabic}\n${a.somali}'),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Aayadda ${a.numberInSurah} waa la koobiyey',
                                        ),
                                        duration: const Duration(seconds: 1),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              a.arabic,
                              textDirection: TextDirection.rtl,
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: _fontSize,
                                height: 1.9,
                                color: inkColor(context),
                              ),
                            ),
                            if (_showTranslation && a.somali.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              const Divider(height: 1),
                              const SizedBox(height: 10),
                              Text(
                                a.somali,
                                style: TextStyle(
                                  fontSize: 14,
                                  height: 1.5,
                                  color: subColor(context),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // STICKY AUDIO PLAYER BAR
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            decoration: BoxDecoration(
              color: cardColor(context),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_duration.inMilliseconds > 0)
                  LinearProgressIndicator(
                    value: (_position.inMilliseconds / _duration.inMilliseconds)
                        .clamp(0.0, 1.0),
                    minHeight: 3,
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.skip_previous_rounded),
                      tooltip: 'Suuraddii hore',
                      onPressed: widget.surah.number > 1
                          ? () => _openAdjacentSurah(-1)
                          : null,
                    ),
                    IconButton(
                      icon: const Icon(Icons.fast_rewind_rounded),
                      tooltip: 'Aayaddii hore',
                      onPressed: _activeAyahIndex > 0
                          ? () => _playIndex(_activeAyahIndex - 1)
                          : null,
                    ),
                    IconButton(
                      icon: Icon(
                        _isPlaying
                            ? Icons.pause_circle_filled_rounded
                            : Icons.play_circle_fill_rounded,
                        size: 36,
                        color: emerald,
                      ),
                      onPressed: () {
                        if (_isPlaying) {
                          audio.player.pause();
                        } else {
                          _playIndex(_activeAyahIndex);
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.fast_forward_rounded),
                      tooltip: 'Aayadda xigta',
                      onPressed: _activeAyahIndex + 1 < _ayahs.length
                          ? () => _playIndex(_activeAyahIndex + 1)
                          : null,
                    ),
                    IconButton(
                      icon: const Icon(Icons.skip_next_rounded),
                      tooltip: 'Suuradda xigta',
                      onPressed: widget.surah.number < 114
                          ? () => _openAdjacentSurah(1)
                          : null,
                    ),
                  ],
                ),
                // Secondary controls on their own row: nine controls in one
                // row overflowed on 360dp screens.
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.repeat_one_rounded,
                        color: audio.repeatAyah ? gold : subColor(context),
                      ),
                      tooltip: 'Ku celi aayadda',
                      onPressed: () =>
                          setState(() => audio.repeatAyah = !audio.repeatAyah),
                    ),
                    TextButton(
                      onPressed: () async {
                        final nextSpeed = audio.speed == 1.0
                            ? 1.25
                            : audio.speed == 1.25
                                ? 1.5
                                : audio.speed == 1.5
                                    ? 0.75
                                    : 1.0;
                        await audio.setSpeed(nextSpeed);
                        setState(() {});
                      },
                      child: Text('${audio.speed}x'),
                    ),
                    IconButton(
                      icon: const Icon(Icons.record_voice_over_rounded),
                      tooltip: 'Dooro Qaariga',
                      onPressed: _showQariPicker,
                    ),
                    if (!kIsWeb)
                      IconButton(
                        icon: Icon(
                          _audioOfflineReady
                              ? Icons.offline_pin_rounded
                              : Icons.download_rounded,
                          color: _audioOfflineReady ? emerald : null,
                        ),
                        tooltip: 'Soo deji codka suuradda',
                        onPressed: _downloadingAudio || _ayahs.isEmpty
                            ? null
                            : () async {
                                setState(() => _downloadingAudio = true);
                                try {
                                  await audio.downloadSurahAudio(
                                    surahNumber: widget.surah.number,
                                    ayahs: _ayahs,
                                    qariId:
                                        StorageService.instance.selectedQari,
                                    onProgress: (_, __) {},
                                  );
                                  await _checkAudioOffline();
                                } finally {
                                  if (mounted) {
                                    setState(() => _downloadingAudio = false);
                                  }
                                }
                              },
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
