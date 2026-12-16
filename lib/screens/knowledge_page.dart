import 'package:flutter/material.dart';

import '../data/asma_ul_husna_data.dart';
import '../data/knowledge_data.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class KnowledgePage extends StatefulWidget {
  const KnowledgePage({super.key});

  @override
  State<KnowledgePage> createState() => _KnowledgePageState();
}

class _KnowledgePageState extends State<KnowledgePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _nameQuery = '';
  late Set<String> _favNames;

  // Quiz state
  int _quizIndex = 0;
  int? _selectedOption;
  int _score = 0;
  bool _quizFinished = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _favNames = StorageService.instance.getFavouriteIds('names99');
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredNames = asmaUlHusna.where((n) {
      if (_nameQuery.isEmpty) return true;
      final q = _nameQuery.toLowerCase();
      return n.translit.toLowerCase().contains(q) ||
          n.somali.toLowerCase().contains(q) ||
          n.english.toLowerCase().contains(q) ||
          n.arabic.contains(_nameQuery) ||
          n.number.toString() == q;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Aqoonta Islaamka'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: gold,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: '99 Magac'),
            Tab(text: 'Nabiyada & Siirada'),
            Tab(text: 'Casharro'),
            Tab(text: 'Su\'aalo (Quiz)'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // TAB 1: 99 NAMES
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  onChanged: (v) => setState(() => _nameQuery = v.trim()),
                  decoration: InputDecoration(
                    hintText: 'Raadi Magacyada Allah (99)...',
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
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Text(
                  'Allah (الله) waa Magaca ugu weyn ee dhammaan magacyada kale ka dhex muuqda. Axaadiista Bukhaari iyo Muslim waxay sheegayaan inuu Allah leeyahay 99 Magac; liiska lambarsan ee halkan ku jira waa kan caanka ah ee riwaayadda At-Tirmidhi, culimadana way ku kala duwan yihiin in liiskaas laftiisu uu yahay hadalka Nabiga ﷺ.',
                  style: AppTextStyles.caption(context),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: filteredNames.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final n = filteredNames[index];
                    final isFav = _favNames.contains('${n.number}');
                    return AppCard(
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor:
                                accentColor(context).withValues(alpha: 0.14),
                            child: Text(
                              '${n.number}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: accentColor(context),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  n.translit,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: inkColor(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  n.somali,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: subColor(context),
                                  ),
                                ),
                                Text(
                                  n.english,
                                  style: AppTextStyles.caption(context),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            n.arabic,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: accentColor(context),
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              isFav
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              color: isFav ? gold : subColor(context),
                            ),
                            onPressed: () async {
                              await StorageService.instance
                                  .toggleFavouriteId('names99', '${n.number}');
                              setState(
                                () => _favNames = StorageService.instance
                                    .getFavouriteIds('names99'),
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),

          // TAB 2: PROPHETS & SEERAH
          const _LessonList(lessons: prophetStories),

          // TAB 3: ISLAMIC LESSONS
          const _LessonList(lessons: islamicLessons),

          // TAB 4: QUIZ
          _buildQuizTab(context),
        ],
      ),
    );
  }

  Widget _buildQuizTab(BuildContext context) {
    final best = StorageService.instance.bestQuizScore;

    if (_quizFinished) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: AppCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.emoji_events_rounded, color: gold, size: 54),
                const SizedBox(height: 12),
                Text(
                  'Natiijadaada: $_score / ${quizQuestions.length}',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: inkColor(context),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Dhibcaha ugu sarreeya: $best / ${quizQuestions.length}',
                  style: TextStyle(color: subColor(context)),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () {
                    setState(() {
                      _quizIndex = 0;
                      _selectedOption = null;
                      _score = 0;
                      _quizFinished = false;
                    });
                  },
                  child: const Text('Mar kale bilow'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final q = quizQuestions[_quizIndex];
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Heerka: ${q.level} • Su\'aasha ${_quizIndex + 1}/${quizQuestions.length}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: accentColor(context),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                q.question,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: inkColor(context),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < q.options.length; i++) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              onTap: _selectedOption != null
                  ? null
                  : () async {
                      haptic();
                      final isCorrect = i == q.correctIndex;
                      final nextScore = isCorrect ? _score + 1 : _score;
                      if (nextScore > StorageService.instance.bestQuizScore) {
                        await StorageService.instance
                            .setBestQuizScore(nextScore);
                      }
                      setState(() {
                        _selectedOption = i;
                        _score = nextScore;
                      });
                    },
              child: Row(
                children: [
                  Icon(
                    _selectedOption == null
                        ? Icons.circle_outlined
                        : i == q.correctIndex
                            ? Icons.check_circle_rounded
                            : i == _selectedOption
                                ? Icons.cancel_rounded
                                : Icons.circle_outlined,
                    color: _selectedOption == null
                        ? subColor(context)
                        : i == q.correctIndex
                            ? emerald
                            : i == _selectedOption
                                ? Colors.red
                                : subColor(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      q.options[i],
                      style: TextStyle(
                        fontSize: 15,
                        color: inkColor(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (_selectedOption != null) ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Faahfaahin:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: accentColor(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(q.explanation, style: TextStyle(color: inkColor(context))),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    setState(() {
                      if (_quizIndex + 1 < quizQuestions.length) {
                        _quizIndex++;
                        _selectedOption = null;
                      } else {
                        _quizFinished = true;
                      }
                    });
                  },
                  child: Text(
                    _quizIndex + 1 < quizQuestions.length
                        ? 'Su\'aasha Xigta'
                        : 'Arag Natiijada',
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _LessonList extends StatelessWidget {
  final List<KnowledgeLesson> lessons;

  const _LessonList({required this.lessons});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: lessons.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final l = lessons[index];
        return AppCard(
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(
              l.title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: inkColor(context),
              ),
            ),
            subtitle: Text(
              '${l.category} • ${l.summary}',
              style: TextStyle(fontSize: 12, color: subColor(context)),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                child: Text(
                  l.details,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.55,
                    color: inkColor(context),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
