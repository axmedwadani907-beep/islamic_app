import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/islamic_data.dart';
import '../models/islamic_models.dart';
import '../services/database_service.dart';
import '../services/mushaf_coordinate_service.dart';
import '../services/quran_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'surah_detail_page.dart';
import 'mushaf_page_screen.dart';

class QuranPage extends StatefulWidget {
  const QuranPage({super.key});

  @override
  State<QuranPage> createState() => _QuranPageState();
}

class _QuranPageState extends State<QuranPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _surahQuery = '';
  String _ayahQuery = '';
  List<QuranSearchHit> _searchHits = [];
  bool _searching = false;
  List<Map<String, dynamic>> _bookmarks = [];
  int _downloadedCount = 0;
  late int _lastReadSurah;
  late int _lastReadAyah;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _tabController = TabController(length: 3, vsync: this);
    // Must be set synchronously: build() reads these before _loadState finishes.
    _lastReadSurah = StorageService.instance.lastReadSurah;
    _lastReadAyah = StorageService.instance.lastReadAyah;
    _loadState();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadState() async {
    final s = StorageService.instance;
    final bms = await DatabaseService.instance.getBookmarks();
    final dl = await DatabaseService.instance.getDownloadedSurahCount();
    if (!mounted) return;
    setState(() {
      _lastReadSurah = s.lastReadSurah;
      _lastReadAyah = s.lastReadAyah;
      _bookmarks = bms;
      _downloadedCount = dl;
    });
  }

  Future<void> _openSurah(SurahInfo surah, {int initialAyah = 1}) async {
    haptic();
    await StorageService.instance.setLastReadSurah(surah.number);
    await StorageService.instance.setLastReadAyah(initialAyah);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SurahDetailPage(
          surah: surah,
          initialAyah: initialAyah,
        ),
      ),
    );
    _loadState();
  }

  Future<void> _openSurahInMushaf(SurahInfo surah) async {
    haptic();
    try {
      final page = await MushafCoordinateService.instance
          .startingPageForSurah(surah.number);
      await StorageService.instance.setLastReadSurah(surah.number);
      await StorageService.instance.setLastReadAyah(1);
      await StorageService.instance.setLastReadPage(page);
      if (!mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) => MushafPageScreen(initialPage: page),
        ),
      );
      if (mounted) await _loadState();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Bogga suuradda lama heli karin: $error')),
      );
    }
  }

  int _searchSeq = 0;

  Future<void> _runAyahSearch(String query) async {
    final seq = ++_searchSeq;
    setState(() {
      _ayahQuery = query;
      _searching = query.trim().isNotEmpty;
    });
    final hits = await QuranService.instance.searchCachedQuran(query);
    // Ignore results of an older keystroke that finish after a newer one.
    if (!mounted || seq != _searchSeq) return;
    setState(() {
      _searchHits = hits;
      _searching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lastSurah = surahList.firstWhere(
      (s) => s.number == _lastReadSurah,
      orElse: () => surahList.first,
    );

    final filteredSurahs = surahList.where((s) {
      if (_surahQuery.isEmpty) return true;
      final q = _surahQuery.toLowerCase();
      return s.name.toLowerCase().contains(q) ||
          s.arabicName.contains(q) ||
          s.number.toString() == q;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quraanka Kariimka'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: gold,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Suuradaha'),
            Tab(text: 'Raadi Aayado'),
            Tab(text: 'Caloomadaha'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // TAB 1: SURAH LIST
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Column(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [darkGreen, emerald],
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: ListTile(
                        onTap: () => openSavedMushaf(context),
                        leading: const CircleAvatar(
                          backgroundColor: Colors.white24,
                          child: Icon(Icons.bookmark_rounded, color: gold),
                        ),
                        title: const Text(
                          'Sii wad Akhriska',
                          style: TextStyle(color: gold, fontSize: 12),
                        ),
                        subtitle: Text(
                          '${lastSurah.number}. ${lastSurah.name} • Aayadda $_lastReadAyah',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (v) => setState(() => _surahQuery = v.trim()),
                      decoration: InputDecoration(
                        hintText: 'Raadi suurad (magac ama lambar)...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true,
                        fillColor: cardColor(context),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  itemCount: filteredSurahs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final s = filteredSurahs[index];
                    return AppCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      onTap: () => _openSurahInMushaf(s),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color:
                                  accentColor(context).withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${s.number}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: accentColor(context),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: inkColor(context),
                                  ),
                                ),
                                Text(
                                  '${s.revelationType} • ${s.ayahs} Aayadood',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: subColor(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            s.arabicName,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: accentColor(context),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),

          // TAB 2: FULL-TEXT SEARCH
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  onChanged: _runAyahSearch,
                  decoration: InputDecoration(
                    hintText: 'Raadi eray Carabi ama Soomaali...',
                    helperText:
                        'Waxay ka raadisaa suuradaha la soo dejiyey ($_downloadedCount/114)',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: cardColor(context),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              if (_searching)
                const Expanded(
                    child: Center(child: CircularProgressIndicator()))
              else if (_ayahQuery.isEmpty)
                Expanded(
                  child: Center(
                    child: Text(
                      'Qor eray si aad uga dhex raadiso aayadaha la kaydiyey.',
                      style: TextStyle(color: subColor(context)),
                    ),
                  ),
                )
              else if (_searchHits.isEmpty)
                Expanded(
                  child: Center(
                    child: Text(
                      'Wax natiijo ah lagama helin suuradaha la kaydiyey.',
                      style: TextStyle(color: subColor(context)),
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: _searchHits.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final hit = _searchHits[index];
                      final surah = surahList.firstWhere(
                        (s) => s.number == hit.surahNumber,
                      );
                      return AppCard(
                        onTap: () => _openSurah(
                          surah,
                          initialAyah: hit.ayahNumber,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              '${hit.surahName} (${hit.surahNumber}:${hit.ayahNumber})',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: accentColor(context),
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              hit.arabic,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontSize: 18,
                                color: inkColor(context),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              hit.translation,
                              style: TextStyle(
                                fontSize: 13,
                                color: subColor(context),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),

          // TAB 3: BOOKMARKS
          _bookmarks.isEmpty
              ? Center(
                  child: Text(
                    'Weli wax calaamad ah (Bookmark) ma aadan kaydin.',
                    style: TextStyle(color: subColor(context)),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _bookmarks.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final bm = _bookmarks[index];
                    final sNum = bm['surah_number'] as int;
                    final aNum = bm['ayah_number'] as int;
                    final note = (bm['note'] as String?) ?? '';
                    final surah = surahList.firstWhere(
                      (s) => s.number == sNum,
                      orElse: () => surahList.first,
                    );
                    return AppCard(
                      onTap: () {
                        final page = bm['page_number'] as int?;
                        if (page != null) {
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => MushafPageScreen(
                                initialPage: page,
                                initialAyahKey: '$sNum:$aNum',
                              ),
                            ),
                          );
                        } else {
                          _openSurah(surah, initialAyah: aNum);
                        }
                      },
                      child: Row(
                        children: [
                          const Icon(Icons.bookmark_rounded, color: gold),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${surah.name} ($sNum:$aNum)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: inkColor(context),
                                  ),
                                ),
                                if (note.isNotEmpty)
                                  Text(
                                    note,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: subColor(context),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () async {
                              await DatabaseService.instance
                                  .removeBookmark(sNum, aNum);
                              _loadState();
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}
