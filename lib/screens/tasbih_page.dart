import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/islamic_data.dart';
import '../models/islamic_models.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class RingPainter extends CustomPainter {
  final double progress;
  final Color track;
  final Color color;

  RingPainter(this.progress, this.track, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 10;
    final base = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    final active = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(c, r, base);
    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      sweep,
      false,
      active,
    );
  }

  @override
  bool shouldRepaint(covariant RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.track != track ||
        oldDelegate.color != color;
  }
}

class TasbihPage extends StatefulWidget {
  const TasbihPage({super.key});

  @override
  State<TasbihPage> createState() => _TasbihPageState();
}

class _TasbihPageState extends State<TasbihPage> {
  late int _selectedIdx;
  late int _count;
  late int _todayTotal;
  late int _allTimeTotal;
  late bool _soundEnabled;
  late List<Dhikr> _allDhikrs;
  late Set<String> _favs;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final s = StorageService.instance;
    _allDhikrs = [...dhikrs, ...s.getCustomDhikrs()];
    _selectedIdx = s.getSelectedDhikrIndex().clamp(0, _allDhikrs.length - 1);
    _count = s.getDhikrItemCount(_selectedIdx);
    _todayTotal = s.getTodayDhikrCount();
    _allTimeTotal = s.getAllTimeDhikrCount();
    _soundEnabled = s.tasbihSoundEnabled;
    _favs = s.getFavouriteIds('tasbih');
  }

  Future<void> _increment() async {
    final target = _allDhikrs[_selectedIdx].target;
    final next = _count + 1;
    haptic(next % target == 0);
    if (_soundEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
    await StorageService.instance.setDhikrItemCount(_selectedIdx, next);
    await StorageService.instance.incrementTodayDhikr();
    if (!mounted) return;
    setState(() {
      _count = next;
      _todayTotal++;
      _allTimeTotal++;
    });
  }

  Future<void> _reset() async {
    haptic(true);
    await StorageService.instance.setDhikrItemCount(_selectedIdx, 0);
    if (!mounted) return;
    setState(() => _count = 0);
  }

  Future<void> _selectDhikr(int idx) async {
    haptic();
    await StorageService.instance.setSelectedDhikrIndex(idx);
    if (!mounted) return;
    setState(() {
      _selectedIdx = idx;
      _count = StorageService.instance.getDhikrItemCount(idx);
    });
  }

  Future<void> _addCustomDhikr() async {
    final nameCtrl = TextEditingController();
    final arabicCtrl = TextEditingController();
    final targetCtrl = TextEditingController(text: '33');

    final added = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ku dar Dhikr Cusub'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Magaca Dhikr-ka'),
            ),
            TextField(
              controller: arabicCtrl,
              decoration:
                  const InputDecoration(labelText: 'Qoraalka Carabiga (ikhtiyaari)'),
            ),
            TextField(
              controller: targetCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Hadafka (Tusaale: 33)'),
            ),
          ],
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

    if (added == true && nameCtrl.text.trim().isNotEmpty) {
      final target = int.tryParse(targetCtrl.text.trim()) ?? 33;
      await StorageService.instance.addCustomDhikr(
        Dhikr(
          arabicCtrl.text.trim().isEmpty
              ? nameCtrl.text.trim()
              : arabicCtrl.text.trim(),
          nameCtrl.text.trim(),
          'Dhikr gaar ah',
          target.clamp(1, 10000),
        ),
      );
      setState(_load);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = _allDhikrs[_selectedIdx];
    final progress = (_count % current.target == 0 && _count > 0)
        ? 1.0
        : (_count % current.target) / current.target;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasbiix'),
        actions: [
          IconButton(
            icon: Icon(
              _soundEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
            ),
            tooltip: 'Codka taabashada',
            onPressed: () async {
              final next = !_soundEnabled;
              await StorageService.instance.setTasbihSoundEnabled(next);
              setState(() => _soundEnabled = next);
            },
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Ku dar Dhikr',
            onPressed: _addCustomDhikr,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Eber ka dhig',
            onPressed: _reset,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          AppCard(
            child: Column(
              children: [
                Text(
                  current.arabic,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: inkColor(context),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  current.name,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: accentColor(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  current.meaning,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: subColor(context)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: GestureDetector(
              onTap: _increment,
              child: SizedBox(
                width: 230,
                height: 230,
                child: CustomPaint(
                  painter: RingPainter(
                    progress,
                    accentColor(context).withValues(alpha: 0.16),
                    gold,
                  ),
                  child: Center(
                    child: Container(
                      width: 184,
                      height: 184,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [darkGreen, emerald],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: emerald.withValues(alpha: 0.35),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$_count',
                            style: const TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'Hadaf: ${current.target}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: gold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  icon: Icons.today_rounded,
                  value: '$_todayTotal',
                  label: 'Maanta',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  icon: Icons.history_rounded,
                  value: '$_allTimeTotal',
                  label: 'Wadarta Guud',
                  color: gold,
                ),
              ),
            ],
          ),
          const SectionTitle('Dooro Dhikr'),
          for (var i = 0; i < _allDhikrs.length; i++) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                onTap: () => _selectDhikr(i),
                child: Row(
                  children: [
                    Icon(
                      i == _selectedIdx
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: i == _selectedIdx ? gold : subColor(context),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _allDhikrs[i].name,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: inkColor(context),
                            ),
                          ),
                          Text(
                            'Hadaf: ${_allDhikrs[i].target}',
                            style: TextStyle(
                              fontSize: 12,
                              color: subColor(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        _favs.contains(_allDhikrs[i].name)
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: _favs.contains(_allDhikrs[i].name)
                            ? gold
                            : subColor(context),
                      ),
                      onPressed: () async {
                        await StorageService.instance
                            .toggleFavouriteId('tasbih', _allDhikrs[i].name);
                        setState(
                          () => _favs =
                              StorageService.instance.getFavouriteIds('tasbih'),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
