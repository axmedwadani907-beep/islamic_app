import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:just_audio/just_audio.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/services.dart';

import '../data/islamic_data.dart';
import '../models/islamic_models.dart';
import '../services/database_service.dart';
import '../services/mushaf_coordinate_service.dart';
import '../services/quran_audio_service.dart';
import '../services/quran_service.dart';
import '../services/storage_service.dart';

class MushafPageScreen extends StatefulWidget {
  final int initialPage;
  final String? initialAyahKey;
  final String? initialHighlightAyahKey;

  const MushafPageScreen({
    super.key,
    this.initialPage = 1,
    this.initialAyahKey,
    this.initialHighlightAyahKey,
  });

  @override
  State<MushafPageScreen> createState() => _MushafPageScreenState();
}

class _MushafPageScreenState extends State<MushafPageScreen> {
  static final Future<Map<int, _MushafPagePresentationInfo>> _pageInfoIndex =
      _loadPagePresentationInfo();

  StreamSubscription<PlayerState>? _playerSubscription;
  final Map<int, Future<List<AyahItem>>> _surahFutures = {};
  Set<String> _bookmarked = {};
  int _currentPage = 1;
  double _zoom = 1;
  Offset _zoomOffset = Offset.zero;
  int _pageTransitionDirection = 1;
  String? _selectedAyahKey;
  String? _playingAyahKey;
  String? _lastPersistedReadingKey;
  int? _playbackSurahNumber;
  List<AyahItem> _playbackAyahs = const [];
  int _playbackIndex = -1;
  int _audioRequestId = 0;
  bool _isPlaying = false;
  bool _isLoadingAudio = false;
  bool _advancingAudio = false;
  bool _showReaderControls = false;
  bool _hasActiveAudio = false;
  bool _miniPlayerDismissed = false;
  late String _selectedQariId;
  String? _currentPlaybackQariId;

  String? get _highlightedAyahKey =>
      mushafAudioHighlightKey(isPlaying: _isPlaying, ayahKey: _playingAyahKey);

  @override
  void initState() {
    super.initState();
    _currentPage =
        widget.initialPage.clamp(1, MushafCoordinateService.pageCount).toInt();
    _selectedAyahKey = widget.initialHighlightAyahKey ?? widget.initialAyahKey;
    _selectedQariId = StorageService.instance.selectedQari;
    _playerSubscription =
        QuranAudioService.instance.player.playerStateStream.listen(
      _onPlayerState,
      onError: (Object error) => _showMessage('Codka wuu istaagay: $error'),
    );
    unawaited(_loadBookmarks());
    unawaited(_setPage(
      _currentPage,
      preferredAyahKey: _selectedAyahKey,
    ));
    if (widget.initialAyahKey != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openAyahKey(widget.initialAyahKey!);
      });
    }
  }

  @override
  void dispose() {
    _audioRequestId++;
    _playerSubscription?.cancel();
    unawaited(QuranAudioService.instance.player.stop());
    super.dispose();
  }

  void _onPlayerState(PlayerState state) {
    if (!mounted) return;
    setState(() => _isPlaying = state.playing);
    if (state.processingState == ProcessingState.completed &&
        !_advancingAudio &&
        !QuranAudioService.instance.repeatAyah) {
      unawaited(_advanceOnCompletion());
    }
  }

  Future<void> _advanceOnCompletion() async {
    if (_playbackIndex < 0 || _playbackAyahs.isEmpty || _advancingAudio) return;
    _advancingAudio = true;
    try {
      if (_playbackIndex + 1 < _playbackAyahs.length) {
        await _playbackAt(_playbackIndex + 1);
      } else if (QuranAudioService.instance.repeatSurah) {
        await _playbackAt(0);
      } else if (mounted) {
        setState(() {
          _isPlaying = false;
          _playingAyahKey = null;
          _hasActiveAudio = false;
        });
      }
    } finally {
      _advancingAudio = false;
    }
  }

  Future<void> _setPage(
    int page, {
    String? preferredAyahKey,
    bool saveReading = true,
  }) async {
    if (page < 1 || page > MushafCoordinateService.pageCount) return;
    if (page != _currentPage) {
      setState(() {
        _currentPage = page;
        _zoom = 1;
        _zoomOffset = Offset.zero;
      });
    }
    try {
      final data = await MushafCoordinateService.instance.loadPage(page);
      final hasPreferred = preferredAyahKey != null &&
          data.geometry.regions.any((word) => word.ayahKey == preferredAyahKey);
      final ayahKey =
          hasPreferred ? preferredAyahKey : data.geometry.firstAyahKey;
      if (ayahKey == null) return;
      if (mounted) setState(() => _selectedAyahKey = ayahKey);
      if (saveReading) await _persistReadingKey(ayahKey, page);
    } catch (error) {
      _showMessage('Bogga lama kaydin karin: $error');
    }
  }

  Future<void> _persistReadingKey(String key, int page) async {
    final reference = _parseAyahKey(key);
    if (reference == null) return;
    final positionKey = '$key@$page';
    if (_lastPersistedReadingKey == positionKey) return;
    _lastPersistedReadingKey = positionKey;
    await Future.wait([
      DatabaseService.instance.saveQuranReadingProgress(
        surahNumber: reference.$1,
        ayahNumber: reference.$2,
        pageNumber: page,
      ),
      StorageService.instance.setLastReadSurah(reference.$1),
      StorageService.instance.setLastReadAyah(reference.$2),
      StorageService.instance.setLastReadPage(page),
    ]);
  }

  (int, int)? _parseAyahKey(String key) {
    final parts = key.split(':');
    if (parts.length != 2) return null;
    final surah = int.tryParse(parts[0]);
    final ayah = int.tryParse(parts[1]);
    if (surah == null || ayah == null) return null;
    return (surah, ayah);
  }

  Future<void> _navigatePage(int delta) {
    final target = mushafBoundedPageTarget(_currentPage, delta);
    if (target == null) return Future<void>.value();
    _pageTransitionDirection = delta;
    return _setPage(target);
  }

  void _zoomBy(double delta) {
    final next = (_zoom + delta).clamp(1.0, 3.0).toDouble();
    setState(() {
      _zoomOffset = _zoom == 0 ? Offset.zero : _zoomOffset * (next / _zoom);
      _zoom = next;
    });
  }

  void _setZoomTransform(double scale, Offset offset) {
    if (!mounted) return;
    setState(() {
      _zoom = scale.clamp(1.0, 3.0).toDouble();
      _zoomOffset = offset;
    });
  }

  Future<void> _loadBookmarks() async {
    final rows = await DatabaseService.instance.getBookmarks();
    if (!mounted) return;
    setState(() {
      _bookmarked = rows
          .map((row) => '${row['surah_number']}:${row['ayah_number']}')
          .toSet();
    });
  }

  Future<List<AyahItem>> _ayahsForSurah(int surahNumber) {
    return _surahFutures.putIfAbsent(surahNumber, () async {
      try {
        return await QuranService.instance.fetchSurah(
          surahNumber,
          editionOverride: 'so.abduh',
        );
      } catch (_) {
        _surahFutures.remove(surahNumber);
        rethrow;
      }
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _openAyahKey(String key) async {
    final parts = key.split(':');
    if (parts.length != 2) return;
    final surahNumber = int.tryParse(parts[0]);
    final ayahNumber = int.tryParse(parts[1]);
    if (surahNumber == null || ayahNumber == null) return;
    try {
      final ayahs = await _ayahsForSurah(surahNumber);
      final ayah = ayahs.firstWhere(
        (item) => item.numberInSurah == ayahNumber,
      );
      if (mounted) await _showActions(surahNumber, ayah, _currentPage);
    } catch (error) {
      _showMessage('Aayadda lama heli karin: $error');
    }
  }

  Future<void> _selectAyah(String key, int page) async {
    final parts = key.split(':');
    if (parts.length != 2) return;
    final surahNumber = int.tryParse(parts[0]);
    final ayahNumber = int.tryParse(parts[1]);
    if (surahNumber == null || ayahNumber == null) return;
    try {
      final ayahs = await _ayahsForSurah(surahNumber);
      final ayah = ayahs.firstWhere(
        (item) => item.numberInSurah == ayahNumber,
      );
      if (mounted) await _showActions(surahNumber, ayah, page);
    } catch (error) {
      _showMessage('Aayadda lama heli karin: $error');
    }
  }

  Future<void> _showActions(int surahNumber, AyahItem ayah, int page) async {
    final surah = surahList.firstWhere((item) => item.number == surahNumber);
    final key = '$surahNumber:${ayah.numberInSurah}';
    final isBookmarked = _bookmarked.contains(key);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${surah.arabicName} • ${surah.number}:${ayah.numberInSurah} • Bogga $page',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                ayah.arabic,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, height: 1.8),
              ),
              const Divider(),
              _actionTile(
                icon: Icons.menu_book_rounded,
                title: 'tafsiir',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showTafsir(surah, ayah);
                },
              ),
              _actionTile(
                icon: Icons.translate_rounded,
                title: 'Turjumaad',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showTranslation(ayah, surah);
                },
              ),
              _actionTile(
                icon: Icons.play_arrow_rounded,
                title: 'Dhageesi',
                onTap: () {
                  Navigator.pop(sheetContext);
                  unawaited(_startPlayback(surahNumber, ayah.numberInSurah));
                },
              ),
              _actionTile(
                icon: isBookmarked
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                title: isBookmarked ? 'Ka saar kaydka' : 'Kudar kaydka',
                onTap: () async {
                  Navigator.pop(sheetContext);
                  if (isBookmarked) {
                    await DatabaseService.instance
                        .removeBookmark(surahNumber, ayah.numberInSurah);
                  } else {
                    await DatabaseService.instance.upsertBookmark(
                      surahNumber: surahNumber,
                      ayahNumber: ayah.numberInSurah,
                      page: page,
                    );
                  }
                  await _loadBookmarks();
                },
              ),
              _actionTile(
                icon: Icons.share_rounded,
                title: 'La wadaag',
                onTap: () {
                  Navigator.pop(sheetContext);
                  Share.share(
                    '${ayah.arabic}\n\n${ayah.somali}\n\n— ${surah.name} ($key)',
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  ListTile _actionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) =>
      ListTile(leading: Icon(icon), title: Text(title), onTap: onTap);

  Future<void> _showTranslation(AyahItem ayah, SurahInfo surah) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${surah.name} (${surah.number}:${ayah.numberInSurah})'),
                const SizedBox(height: 12),
                Text(
                  ayah.arabic,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontSize: 24, height: 1.8),
                ),
                const Divider(height: 28),
                Text(
                  ayah.somali.isEmpty
                      ? 'Turjumaadda Soomaaliga lama heli karo offline.'
                      : ayah.somali,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.left,
                  style: const TextStyle(fontSize: 17, height: 1.7),
                ),
                if (ayah.somali.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text('Turjumaad: Sheikh Maxamuud Maxamed Cabduhu'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showTafsir(SurahInfo surah, AyahItem ayah) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          builder: (context, scrollController) => FutureBuilder<String>(
            future: QuranService.instance
                .fetchAyahTafsir(surah.number, ayah.numberInSurah),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Tafsiirka lama heli karo hadda.'),
                  ),
                );
              }
              return ListView(
                controller: scrollController,
                padding: const EdgeInsets.all(20),
                children: [
                  Text('${surah.name} (${surah.number}:${ayah.numberInSurah})'),
                  const SizedBox(height: 12),
                  Text(
                    ayah.arabic,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 22, height: 1.8),
                  ),
                  const Divider(height: 28),
                  Text(
                    snapshot.data ?? '',
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 18, height: 1.8),
                  ),
                  const SizedBox(height: 12),
                  const Text(QuranService.tafsirAttribution),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _goToPage() async {
    final controller = TextEditingController(text: '$_currentPage');
    final page = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tag bogga'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: '1–604'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Ka noqo'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              int.tryParse(controller.text),
            ),
            child: const Text('Tag'),
          ),
        ],
      ),
    );
    if (page == null || page < 1 || page > MushafCoordinateService.pageCount) {
      return;
    }
    await _setPage(page);
  }

  Future<void> _startPlayback(int surahNumber, int ayahNumber) async {
    try {
      final ayahs = await _ayahsForSurah(surahNumber);
      final index =
          ayahs.indexWhere((item) => item.numberInSurah == ayahNumber);
      if (index < 0) throw StateError('Ayah $surahNumber:$ayahNumber missing');
      _playbackSurahNumber = surahNumber;
      _playbackAyahs = ayahs;
      await _playbackAt(index);
    } catch (error) {
      _showMessage('Codka lama bilaabi karin: $error');
    }
  }

  Future<void> _playbackAt(int index) async {
    final surah = _playbackSurahNumber;
    if (surah == null || index < 0 || index >= _playbackAyahs.length) return;
    final request = ++_audioRequestId;

    final ayah = _playbackAyahs[index];
    _currentPlaybackQariId = StorageService.instance.selectedQari;

    // تحديث الحالة فوراً قبل التشغيل
    if (mounted) {
      setState(() {
        _playbackIndex = index;
        _playingAyahKey = '$surah:${ayah.numberInSurah}';
        _selectedAyahKey = _playingAyahKey;
        _isLoadingAudio = true;
        _hasActiveAudio = true;
        _miniPlayerDismissed = false;
      });
    }

    try {
      await QuranAudioService.instance.playAyah(
        surahNumber: surah,
        ayah: ayah,
      );

      if (!mounted || request != _audioRequestId) return;

      if (mounted) {
        setState(() {
          _isLoadingAudio = false;
          _isPlaying = true;
        });
      }

      final page = await MushafCoordinateService.instance.pageForAyah(
        surah,
        ayah.numberInSurah,
      );
      unawaited(DatabaseService.instance.saveQuranPlaybackPosition(
        surahNumber: surah,
        ayahNumber: ayah.numberInSurah,
        pageNumber: page,
      ));
      if (page != _currentPage) {
        await _setPage(page,
            preferredAyahKey: _playingAyahKey, saveReading: false);
      }
      if (index + 1 < _playbackAyahs.length) {
        unawaited(QuranAudioService.instance.prefetchAyah(
          surahNumber: surah,
          ayah: _playbackAyahs[index + 1],
        ));
      }
    } catch (error) {
      if (request == _audioRequestId) {
        if (mounted) {
          setState(() {
            _isLoadingAudio = false;
            _isPlaying = false;
          });
        }
        _showMessage('Codka lama bilaabi karin: $error');
      }
    }
  }

  Future<void> _togglePlayback() async {
    final player = QuranAudioService.instance.player;
    if (_isLoadingAudio) return;
    if (_isPlaying) {
      await player.pause();
    } else if (_playbackIndex >= 0) {
      if (player.processingState == ProcessingState.completed) {
        await _playbackAt(_playbackIndex);
      } else {
        await player.play();
      }
    } else {
      final key = _selectedAyahKey;
      if (key != null) {
        final ref = _parseAyahKey(key);
        if (ref != null) await _startPlayback(ref.$1, ref.$2);
      }
    }
  }

  Future<void> _stopPlayback() async {
    _audioRequestId++;
    await QuranAudioService.instance.player.stop();
    if (mounted) {
      setState(() {
        _isPlaying = false;
        _isLoadingAudio = false;
        _playingAyahKey = null;
        _hasActiveAudio = false;
      });
    }
  }

  Future<void> _movePlayback(int delta) async {
    if (_playbackIndex < 0) return;
    final next = _playbackIndex + delta;
    if (next >= 0 && next < _playbackAyahs.length) await _playbackAt(next);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            bottom: _miniPlayerVisible ? 112 : 0,
            child: Column(
              children: [
                _pageInformationHeader(),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) {
                      final direction =
                          animation.status == AnimationStatus.reverse
                              ? -_pageTransitionDirection
                              : _pageTransitionDirection;
                      return SlideTransition(
                        position: Tween<Offset>(
                          begin: Offset(-direction * 0.08, 0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      );
                    },
                    child: _MushafPageView(
                      key: ValueKey(_currentPage),
                      page: _currentPage,
                      zoom: _zoom,
                      zoomOffset: _zoomOffset,
                      highlightAyahKey: _highlightedAyahKey,
                      onEmptyTap: _toggleReaderControls,
                      onPageSwipe: _navigatePage,
                      onZoomChanged: _setZoomTransform,
                      onSelect: (key, page) {
                        setState(() => _selectedAyahKey = key);
                        unawaited(_persistReadingKey(key, page));
                        unawaited(_selectAyah(key, page));
                      },
                    ),
                  ),
                ),
                _pageNumberBadge(),
              ],
            ),
          ),
          _readerControls(),
          if (_miniPlayerVisible) _floatingAudioPlayer(),
        ],
      ),
    );
  }

  bool get _miniPlayerVisible =>
      _hasActiveAudio && !_miniPlayerDismissed && _playbackSurahNumber != null;

  Widget _pageInformationHeader() =>
      FutureBuilder<Map<int, _MushafPagePresentationInfo>>(
        future: _pageInfoIndex,
        builder: (context, snapshot) {
          final info = snapshot.data?[_currentPage];
          return SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 4),
              child: SizedBox(
                height: 34,
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Row(
                    children: [
                      Text(
                        'الجزء ${_arabicDigits(info?.juz ?? 0)}  •  '
                        'الحزب ${_arabicDigits(info?.hizb ?? 0)}  •  '
                        'الصفحة ${_arabicDigits(_currentPage)}',
                        style: const TextStyle(
                          color: Color(0xFF64766A),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Spacer(),
                      Flexible(
                        child: Text(
                          info?.surahNames.join('  •  ') ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.left,
                          style: const TextStyle(
                            color: Color(0xFF26362D),
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );

  Widget _pageNumberBadge() => SafeArea(
        top: false,
        child: SizedBox(
          height: 32,
          child: Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 18, bottom: 5),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFFE5EEE6),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 13, vertical: 3),
                  child: Text(
                    _arabicDigits(_currentPage),
                    style: const TextStyle(
                      color: Color(0xFF52695A),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  void _toggleReaderControls() =>
      setState(() => _showReaderControls = !_showReaderControls);

  Widget _readerControls() => Positioned.fill(
        bottom: _miniPlayerVisible ? 112 : 0,
        child: IgnorePointer(
          ignoring: !_showReaderControls,
          child: AnimatedOpacity(
            opacity: _showReaderControls ? 1 : 0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            child: SafeArea(
              child: Stack(
                children: [
                  Positioned(
                    top: 12,
                    left: 12,
                    right: 12,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _controlSurface(
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            IconButton(
                              tooltip: 'Xir akhristaha',
                              onPressed: () => Navigator.maybePop(context),
                              icon: const Icon(Icons.close_rounded),
                            ),
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(mushafPageIndicator(_currentPage),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ),
                            IconButton(
                              tooltip: 'Tag bogga',
                              onPressed: _goToPage,
                              icon: const Icon(Icons.find_in_page_rounded),
                            ),
                          ]),
                        ),
                        _controlSurface(
                            child: IconButton(
                          onPressed: _togglePlayback,
                          icon: const Icon(Icons.play_arrow_rounded),
                        )),
                        _controlSurface(
                          child: PopupMenuButton<String>(
                            tooltip: 'Dooro qaari',
                            initialValue: _selectedQariId,
                            icon: const Icon(Icons.graphic_eq_rounded),
                            onSelected: (id) async {
                              await StorageService.instance.setSelectedQari(id);
                              if (mounted) setState(() => _selectedQariId = id);
                            },
                            itemBuilder: (_) => availableQaris
                                .map((qari) => PopupMenuItem(
                                      value: qari.id,
                                      child: Text(qari.name),
                                    ))
                                .toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: Center(
                      child: _controlSurface(
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            tooltip: 'Bogagii hore',
                            onPressed: _currentPage > 1
                                ? () => _navigatePage(-1)
                                : null,
                            icon: const Icon(Icons.chevron_right),
                          ),
                          IconButton(
                            tooltip: 'Yaree',
                            onPressed: _zoom > 1 ? () => _zoomBy(-0.25) : null,
                            icon: const Icon(Icons.zoom_out),
                          ),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(mushafPageIndicator(_currentPage)),
                          ),
                          IconButton(
                            tooltip: 'Waynee',
                            onPressed: _zoom < 3 ? () => _zoomBy(0.25) : null,
                            icon: const Icon(Icons.zoom_in),
                          ),
                          IconButton(
                            tooltip: 'Bogga xiga',
                            onPressed: _currentPage < 604
                                ? () => _navigatePage(1)
                                : null,
                            icon: const Icon(Icons.chevron_left),
                          ),
                          if (_miniPlayerDismissed && _hasActiveAudio)
                            IconButton(
                              tooltip: 'Muuji cod-bixiyaha',
                              onPressed: () =>
                                  setState(() => _miniPlayerDismissed = false),
                              icon: const Icon(Icons.music_note_rounded),
                            ),
                        ]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _controlSurface({required Widget child}) => DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFFFDFBF5).withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
                color: Color(0x26000000), blurRadius: 14, offset: Offset(0, 4))
          ],
        ),
        child: child,
      );

  Widget _floatingAudioPlayer() {
    final surahNumber = _playbackSurahNumber!;
    final surah = surahList.firstWhere((item) => item.number == surahNumber);
    final qari = availableQaris.firstWhere(
      (item) => item.id == (_currentPlaybackQariId ?? _selectedQariId),
      orElse: () => availableQaris.first,
    );
    final ayahNumber =
        _playbackIndex >= 0 && _playbackIndex < _playbackAyahs.length
            ? _playbackAyahs[_playbackIndex].numberInSurah
            : 1;
    return Positioned(
      left: 12,
      right: 12,
      bottom: 8,
      child: SafeArea(
        top: false,
        child: Material(
          elevation: 10,
          color: const Color(0xFFFDFBF5),
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 21,
                  backgroundColor:
                      const Color(0xFF0C6B4F).withValues(alpha: 0.12),
                  child: const Icon(Icons.graphic_eq_rounded,
                      color: Color(0xFF0C6B4F)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(qari.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF59635D))),
                      Text('${surah.name} • Aayadda $ayahNumber',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13)),
                    ],
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: _togglePlayback,
                  icon: Icon(_isLoadingAudio
                      ? Icons.hourglass_top
                      : _isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Aayaddii hore',
                  onPressed: () => _movePlayback(-1),
                  icon: const Icon(Icons.skip_previous_rounded),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _movePlayback(1),
                  icon: const Icon(Icons.skip_next_rounded),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Ikhtiyaarrada codka',
                  onSelected: (action) {
                    if (action == 'stop') unawaited(_stopPlayback());
                    if (action == 'hide') {
                      setState(() => _miniPlayerDismissed = true);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'stop', child: Text('Jooji codka')),
                    PopupMenuItem(
                        value: 'hide', child: Text('Qari ciyaaryahanka')),
                  ],
                  icon: const Icon(Icons.more_vert_rounded),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<Map<int, _MushafPagePresentationInfo>>
    _loadPagePresentationInfo() async {
  final source = jsonDecode(
    await rootBundle.loadString('assets/mushaf/index/pages.json'),
  ) as Map<String, dynamic>;
  if (source['schema'] != 'quran-svg-elements/pages' ||
      source['schema_version'] != '1.0.0') {
    throw const FormatException('Unsupported Mushaf presentation metadata');
  }

  var currentJuz = 0;
  var currentHizb = 0;
  final result = <int, _MushafPagePresentationInfo>{};
  for (final rawPage in source['pages'] as List<dynamic>) {
    final page = rawPage as Map<String, dynamic>;
    final divisions = page['divisions'] as Map<String, dynamic>? ?? const {};
    final firstAyah = page['first_ayah'] as String?;

    void applyDivision(dynamic rawDivision) {
      if (rawDivision is! Map<String, dynamic>) return;
      final juz = rawDivision['juz'];
      if (juz is num && juz > 0) currentJuz = juz.toInt();
      final hizb = rawDivision['hizb'];
      if (hizb is num && hizb > 0) currentHizb = hizb.toInt();
      final quarter = rawDivision['rubu_al_hizb'];
      if (quarter is num && quarter > 0) {
        currentHizb = (quarter.toInt() + 3) ~/ 4;
      }
    }

    if (firstAyah != null) applyDivision(divisions[firstAyah]);
    final surahNumbers = (page['surahs'] as List<dynamic>).cast<int>();
    result[page['page'] as int] = _MushafPagePresentationInfo(
      juz: currentJuz,
      hizb: currentHizb,
      surahNames: surahNumbers
          .map((number) => surahList.firstWhere((s) => s.number == number))
          .map((surah) => surah.arabicName)
          .toList(growable: false),
    );

    for (final division in divisions.entries) {
      if (division.key != firstAyah) applyDivision(division.value);
    }
  }
  if (result.length != MushafCoordinateService.pageCount) {
    throw const FormatException(
        'Mushaf presentation metadata page count mismatch');
  }
  return Map.unmodifiable(result);
}

String _arabicDigits(int? number) {
  if (number == null || number < 1) return '—';
  const digits = '٠١٢٣٤٥٦٧٨٩';
  return number
      .toString()
      .split('')
      .map((digit) => digits[int.parse(digit)])
      .join();
}

/// Maps a screen-space touch through the display transform into original
/// Mushaf SVG viewBox units. Null means the touch landed outside the page.
Offset? mushafOriginalPointForTouch({
  required Offset localPosition,
  required Size viewportSize,
  required Size pageSize,
  required double zoom,
  required Offset zoomOffset,
  required MushafViewBox viewBox,
}) {
  if (zoom <= 0) return null;
  final imagePoint = Offset(
    (localPosition.dx - viewportSize.width / 2 - zoomOffset.dx) / zoom +
        pageSize.width / 2,
    (localPosition.dy - viewportSize.height / 2 - zoomOffset.dy) / zoom +
        pageSize.height / 2,
  );
  if (imagePoint.dx < 0 ||
      imagePoint.dy < 0 ||
      imagePoint.dx > pageSize.width ||
      imagePoint.dy > pageSize.height) {
    return null;
  }
  return viewBox.mapWidgetPoint(imagePoint, pageSize);
}

/// Returns +1 for a right-to-left next-page swipe, -1 for previous.
int? mushafPageSwipeDelta(
  Offset displacement, {
  required bool multiTouch,
  required double zoom,
}) {
  if (multiTouch || zoom > 1.01 || displacement.dy.abs() >= 90) return null;
  if (displacement.dx <= -56) return 1;
  if (displacement.dx >= 56) return -1;
  return null;
}

int? mushafBoundedPageTarget(int currentPage, int delta) {
  final target = currentPage + delta;
  if (target < 1 || target > MushafCoordinateService.pageCount) return null;
  return target;
}

String mushafPageIndicator(int currentPage) =>
    '${MushafCoordinateService.pageCount} / $currentPage';

String? mushafAudioHighlightKey({
  required bool isPlaying,
  required String? ayahKey,
}) =>
    isPlaying ? ayahKey : null;

class _MushafPagePresentationInfo {
  final int juz;
  final int hizb;
  final List<String> surahNames;

  const _MushafPagePresentationInfo({
    required this.juz,
    required this.hizb,
    required this.surahNames,
  });
}

class _RenderedMushafPage {
  final MushafPageData data;
  final PictureInfo picture;
  final MushafViewBox visibleViewBox;

  const _RenderedMushafPage({
    required this.data,
    required this.picture,
    required this.visibleViewBox,
  });
}

/// Finds the actual painted SVG bounds by rasterizing its decoded vector at
/// two samples per viewBox unit. This includes banners, Basmala, ornaments,
/// markers, and glyphs, unlike the word-coordinate sidecar alone.
Future<Rect?> mushafVisibleInkBounds(PictureInfo pictureInfo) async {
  const rasterScale = 2.0;
  final rasterWidth = (pictureInfo.size.width * rasterScale).ceil();
  final rasterHeight = (pictureInfo.size.height * rasterScale).ceil();
  if (rasterWidth <= 0 || rasterHeight <= 0) return null;

  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(
    recorder,
    Rect.fromLTWH(0, 0, rasterWidth.toDouble(), rasterHeight.toDouble()),
  )..scale(rasterScale);
  canvas.drawPicture(pictureInfo.picture);
  final rasterPicture = recorder.endRecording();
  final image = await rasterPicture.toImage(rasterWidth, rasterHeight);
  rasterPicture.dispose();
  try {
    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (byteData == null) return null;
    final pixels = byteData.buffer.asUint8List(
      byteData.offsetInBytes,
      byteData.lengthInBytes,
    );
    var minX = rasterWidth;
    var minY = rasterHeight;
    var maxX = -1;
    var maxY = -1;
    final rowStride = rasterWidth * 4;
    for (var y = 0; y < rasterHeight; y++) {
      for (var x = 0; x < rasterWidth; x++) {
        if (pixels[y * rowStride + x * 4 + 3] == 0) continue;
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
    if (maxX < minX || maxY < minY) return null;
    final scaleX = pictureInfo.size.width / rasterWidth;
    final scaleY = pictureInfo.size.height / rasterHeight;
    return Rect.fromLTRB(
      minX * scaleX,
      minY * scaleY,
      (maxX + 1) * scaleX,
      (maxY + 1) * scaleY,
    );
  } finally {
    image.dispose();
  }
}

/// Crops only empty space around actual SVG ink and keeps the page's exact
/// aspect ratio. The safety margin protects antialiased edges and ornaments.
MushafViewBox mushafViewBoxForInk(
  MushafViewBox sourceViewBox,
  Rect inkBounds, {
  double safetyMargin = 8,
}) {
  final ink = inkBounds.intersect(sourceViewBox.rect);
  if (ink.isEmpty) return sourceViewBox;
  final aspectRatio = sourceViewBox.width / sourceViewBox.height;
  final requiredWidth = ink.width + safetyMargin * 2;
  final requiredHeight = ink.height + safetyMargin * 2;
  final cropHeight = math.max(requiredHeight, requiredWidth / aspectRatio);
  final cropWidth = cropHeight * aspectRatio;
  if (cropWidth >= sourceViewBox.width || cropHeight >= sourceViewBox.height) {
    return sourceViewBox;
  }
  final left = (ink.center.dx - cropWidth / 2)
      .clamp(sourceViewBox.x, sourceViewBox.x + sourceViewBox.width - cropWidth)
      .toDouble();
  final top = (ink.center.dy - cropHeight / 2)
      .clamp(
          sourceViewBox.y, sourceViewBox.y + sourceViewBox.height - cropHeight)
      .toDouble();
  return MushafViewBox(left, top, cropWidth, cropHeight);
}

class _MushafPicturePainter extends CustomPainter {
  final ui.Picture picture;
  final MushafViewBox sourceViewBox;

  const _MushafPicturePainter({
    required this.picture,
    required this.sourceViewBox,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / sourceViewBox.width;
    final scaleY = size.height / sourceViewBox.height;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.transform(Float64List.fromList([
      scaleX,
      0,
      0,
      0,
      0,
      scaleY,
      0,
      0,
      0,
      0,
      1,
      0,
      -sourceViewBox.x * scaleX,
      -sourceViewBox.y * scaleY,
      0,
      1,
    ]));
    canvas.drawPicture(picture);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MushafPicturePainter oldDelegate) =>
      oldDelegate.picture != picture ||
      oldDelegate.sourceViewBox != sourceViewBox;
}

class _MushafPageView extends StatefulWidget {
  final int page;
  final double zoom;
  final Offset zoomOffset;
  final String? highlightAyahKey;
  final VoidCallback onEmptyTap;
  final ValueChanged<int> onPageSwipe;
  final void Function(double scale, Offset offset) onZoomChanged;
  final void Function(String ayahKey, int page) onSelect;

  const _MushafPageView(
      {super.key,
      required this.page,
      required this.onSelect,
      required this.onEmptyTap,
      required this.onPageSwipe,
      required this.onZoomChanged,
      this.zoom = 1,
      this.zoomOffset = Offset.zero,
      this.highlightAyahKey});

  @override
  State<_MushafPageView> createState() => _MushafPageViewState();
}

class _MushafPageViewState extends State<_MushafPageView> {
  static final Map<int, MushafViewBox> _visibleViewBoxCache = {};

  late Future<_RenderedMushafPage> _pageFuture;
  Offset _gestureStartFocal = Offset.zero;
  Offset _lastFocal = Offset.zero;
  double _gestureStartZoom = 1;
  Offset _gestureStartOffset = Offset.zero;
  bool _gestureHadMultiplePointers = false;

  @override
  void initState() {
    super.initState();
    _pageFuture = _loadRenderedPage(widget.page);
  }

  @override
  void didUpdateWidget(covariant _MushafPageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page != widget.page) {
      _releasePagePicture(_pageFuture);
      _pageFuture = _loadRenderedPage(widget.page);
    }
  }

  @override
  void dispose() {
    _releasePagePicture(_pageFuture);
    super.dispose();
  }

  Future<_RenderedMushafPage> _loadRenderedPage(int page) async {
    final data = await MushafCoordinateService.instance.loadPage(page);
    final picture = await vg.loadPicture(SvgBytesLoader(data.svgBytes), null);
    final cachedViewBox = _visibleViewBoxCache[page];
    late final MushafViewBox visibleViewBox;
    if (cachedViewBox != null) {
      visibleViewBox = cachedViewBox;
    } else {
      var computedViewBox = data.geometry.viewBox;
      try {
        final inkBounds = await mushafVisibleInkBounds(picture);
        if (inkBounds != null) {
          computedViewBox =
              mushafViewBoxForInk(data.geometry.viewBox, inkBounds);
        }
      } catch (_) {
        // Fallback to the full source viewBox if ink-bound inspection fails.
      }
      visibleViewBox = computedViewBox;
      _visibleViewBoxCache[page] = visibleViewBox;
    }
    return _RenderedMushafPage(
      data: data,
      picture: picture,
      visibleViewBox: visibleViewBox,
    );
  }

  Future<void> _releasePagePicture(
      Future<_RenderedMushafPage> pageFuture) async {
    try {
      final page = await pageFuture;
      page.picture.picture.dispose();
    } catch (_) {
      // A failed page load has no decoded picture to release.
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_RenderedMushafPage>(
      future: _pageFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Bogga Quraanka lama furi karin.'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final rendered = snapshot.data!;
        final data = rendered.data;
        final visibleViewBox = rendered.visibleViewBox;
        return LayoutBuilder(
          builder: (context, constraints) {
            final scale = MushafCoordinateService.fittedScale(
              Size(constraints.maxWidth, constraints.maxHeight),
              visibleViewBox,
            );
            final pageSize = Size(
              visibleViewBox.width * scale,
              visibleViewBox.height * scale,
            );
            return ClipRect(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onScaleStart: (details) {
                  _gestureStartFocal = details.localFocalPoint;
                  _lastFocal = details.localFocalPoint;
                  _gestureStartZoom = widget.zoom;
                  _gestureStartOffset = widget.zoomOffset;
                  _gestureHadMultiplePointers = details.pointerCount > 1;
                },
                onScaleUpdate: (details) {
                  _lastFocal = details.localFocalPoint;
                  if (details.pointerCount > 1) {
                    _gestureHadMultiplePointers = true;
                  }
                  if (!_gestureHadMultiplePointers) return;

                  final nextZoom = (_gestureStartZoom * details.scale)
                      .clamp(1.0, 3.0)
                      .toDouble();
                  final center = Offset(
                    constraints.maxWidth / 2,
                    constraints.maxHeight / 2,
                  );
                  final focalFromCenter = details.localFocalPoint - center;
                  final startPointFromCenter =
                      _gestureStartFocal - center - _gestureStartOffset;
                  var nextOffset = focalFromCenter -
                      startPointFromCenter * (nextZoom / _gestureStartZoom);
                  final maxX =
                      ((pageSize.width * nextZoom - constraints.maxWidth) / 2)
                          .clamp(0.0, double.infinity)
                          .toDouble();
                  final maxY =
                      ((pageSize.height * nextZoom - constraints.maxHeight) / 2)
                          .clamp(0.0, double.infinity)
                          .toDouble();
                  nextOffset = Offset(
                    nextOffset.dx.clamp(-maxX, maxX).toDouble(),
                    nextOffset.dy.clamp(-maxY, maxY).toDouble(),
                  );
                  widget.onZoomChanged(nextZoom, nextOffset);
                },
                onScaleEnd: (_) {
                  final displacement = _lastFocal - _gestureStartFocal;
                  final delta = mushafPageSwipeDelta(
                    displacement,
                    multiTouch: _gestureHadMultiplePointers,
                    zoom: widget.zoom,
                  );
                  if (delta != null) widget.onPageSwipe(-delta);
                },
                onTapUp: (details) {
                  final point = mushafOriginalPointForTouch(
                    localPosition: details.localPosition,
                    viewportSize:
                        Size(constraints.maxWidth, constraints.maxHeight),
                    pageSize: pageSize,
                    zoom: widget.zoom,
                    zoomOffset: widget.zoomOffset,
                    viewBox: visibleViewBox,
                  );
                  if (point == null) {
                    widget.onEmptyTap();
                    return;
                  }
                  final ayahKey = data.geometry.hitTest(point);
                  if (ayahKey != null) {
                    widget.onSelect(ayahKey, widget.page);
                  } else {
                    widget.onEmptyTap();
                  }
                },
                child: SizedBox.expand(
                  child: Center(
                    child: Transform.translate(
                      offset: widget.zoomOffset,
                      child: Transform.scale(
                        scale: widget.zoom,
                        child: SizedBox.fromSize(
                          size: pageSize,
                          child: ColoredBox(
                            color: Colors.white,
                            child: Stack(children: [
                              if (widget.highlightAyahKey != null)
                                CustomPaint(
                                  size: pageSize,
                                  painter: _AyahHighlightPainter(
                                    regions: data.geometry.regionsForAyah(
                                        widget.highlightAyahKey!),
                                    viewBox: visibleViewBox,
                                  ),
                                ),
                              CustomPaint(
                                size: pageSize,
                                painter: _MushafPicturePainter(
                                  picture: rendered.picture.picture,
                                  sourceViewBox: visibleViewBox,
                                ),
                              ),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _AyahHighlightPainter extends CustomPainter {
  final List<MushafWordRegion> regions;
  final MushafViewBox viewBox;

  const _AyahHighlightPainter({required this.regions, required this.viewBox});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x6687A88F);
    for (final region in regions) {
      final rect = Rect.fromLTRB(
        (region.box.left - viewBox.x) / viewBox.width * size.width,
        (region.box.top - viewBox.y) / viewBox.height * size.height,
        (region.box.right - viewBox.x) / viewBox.width * size.width,
        (region.box.bottom - viewBox.y) / viewBox.height * size.height,
      );
      canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(2)), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AyahHighlightPainter oldDelegate) =>
      oldDelegate.regions != regions || oldDelegate.viewBox != viewBox;
}

Future<void> openSavedMushaf(BuildContext context) async {
  final db = await DatabaseService.instance.getQuranReadingProgress();
  final storage = StorageService.instance;
  final surah = (db?['surah_number'] as int?) ?? storage.lastReadSurah;
  final ayah = (db?['ayah_number'] as int?) ?? storage.lastReadAyah;
  final page = await MushafCoordinateService.instance.pageForAyah(surah, ayah);
  if (!context.mounted) return;
  await Navigator.push<void>(
    context,
    MaterialPageRoute<void>(
      builder: (_) => MushafPageScreen(
        initialPage: page,
        initialHighlightAyahKey: '$surah:$ayah',
      ),
    ),
  );
}
