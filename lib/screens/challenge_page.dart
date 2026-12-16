import 'package:flutter/material.dart';

import '../data/islamic_data.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../utils/hijri_utils.dart';
import '../widgets/common_widgets.dart';

class ChallengePage extends StatefulWidget {
  const ChallengePage({super.key});

  @override
  State<ChallengePage> createState() => _ChallengePageState();
}

class _ChallengePageState extends State<ChallengePage> {
  late Set<int> _completedDays;
  late Set<int> _todayHabits;
  DateTime? _startDate;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final s = StorageService.instance;
    _completedDays = s.getCompletedChallengeDays();
    _todayHabits = s.getTodayChallengeHabits();
    _startDate = s.getChallengeStartDate();
  }

  Future<void> _startChallenge() async {
    haptic(true);
    final now = DateTime.now();
    await StorageService.instance.setChallengeStartDate(now);
    setState(() => _startDate = now);
  }

  Future<void> _toggleHabit(int index) async {
    haptic();
    if (_startDate == null) {
      await _startChallenge();
    }
    setState(() {
      if (_todayHabits.contains(index)) {
        _todayHabits.remove(index);
      } else {
        _todayHabits.add(index);
      }
    });
    await StorageService.instance.setTodayChallengeHabits(_todayHabits);

    final day = currentChallengeDay(_startDate).clamp(1, 90);
    final allRequiredDone = [
      for (var i = 0; i < challengeHabits.length; i++)
        if (!optionalChallengeHabits.contains(i)) i
    ].every(_todayHabits.contains);
    if (allRequiredDone) {
      if (_completedDays.add(day)) haptic(true);
    } else {
      _completedDays.remove(day); // un-ticking must un-complete the day
    }
    await StorageService.instance.setCompletedChallengeDays(_completedDays);
    if (mounted) setState(() {});
  }

  Future<void> _toggleDay(int day) async {
    haptic();
    if (_startDate == null) {
      await _startChallenge();
    }
    setState(() {
      if (_completedDays.contains(day)) {
        _completedDays.remove(day);
      } else {
        _completedDays.add(day);
      }
    });
    await StorageService.instance.setCompletedChallengeDays(_completedDays);
  }

  Future<void> _resetChallenge() async {
    haptic(true);
    await StorageService.instance.clearChallenge();
    setState(() {
      _completedDays = {};
      _todayHabits = {};
      _startDate = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentDay = currentChallengeDay(_startDate).clamp(0, 90);
    final streak = computeStreak(_completedDays, _startDate);

    return Scaffold(
      appBar: AppBar(
        title: const Text('90 Maalin Challenge'),
        actions: [
          if (_startDate != null)
            IconButton(
              icon: const Icon(Icons.restart_alt_rounded),
              tooltip: 'Dib u bilow',
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Dib u bilow?'),
                    content: const Text(
                        'Horumarkaaga 90-ka maalin dhammaantiis waa la tirtirayaa.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Ka noqo'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Haa, tirtir'),
                      ),
                    ],
                  ),
                );
                if (ok == true) await _resetChallenge();
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [darkGreen, emerald]),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _startDate == null
                      ? 'Bilow Safarkaaga 90-ka Maalin'
                      : 'Maalinta $currentDay / 90',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Dhammaaday: ${_completedDays.length}/90 • Isku xigxig: $streak maalmood',
                  style: const TextStyle(color: gold, fontSize: 14),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _completedDays.length / 90,
                    minHeight: 8,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(gold),
                  ),
                ),
                if (_startDate == null) ...[
                  const SizedBox(height: 14),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: gold,
                      foregroundColor: darkGreen,
                    ),
                    onPressed: _startChallenge,
                    child: const Text('Bilow Maanta'),
                  ),
                ],
              ],
            ),
          ),
          const SectionTitle('Caadooyinka Maanta'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                for (var i = 0; i < challengeHabits.length; i++)
                  CheckboxListTile(
                    value: _todayHabits.contains(i),
                    activeColor: emerald,
                    title: Text(
                      challengeHabits[i],
                      style: TextStyle(color: inkColor(context)),
                    ),
                    onChanged: (_) => _toggleHabit(i),
                  ),
              ],
            ),
          ),
          const SectionTitle('Jadwalka 90-ka Maalin'),
          AppCard(
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 6,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemCount: 90,
              itemBuilder: (context, index) {
                final day = index + 1;
                final done = _completedDays.contains(day);
                return InkWell(
                  onTap: () => _toggleDay(day),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: done
                          ? emerald
                          : accentColor(context).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: day == currentDay
                          ? Border.all(color: gold, width: 2)
                          : null,
                    ),
                    child: Text(
                      '$day',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: done ? Colors.white : inkColor(context),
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
