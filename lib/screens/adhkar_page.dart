import 'package:flutter/material.dart';

import '../data/adhkar_data.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../utils/arabic_utils.dart';
import '../widgets/common_widgets.dart';

class AdhkarPage extends StatefulWidget {
  const AdhkarPage({super.key});

  @override
  State<AdhkarPage> createState() => _AdhkarPageState();
}

class _AdhkarPageState extends State<AdhkarPage> {
  String _selectedCat = 'Dhammaan';
  String _query = '';
  bool _onlyFavs = false;
  late Set<String> _favs;

  @override
  void initState() {
    super.initState();
    _favs = StorageService.instance.getFavouriteIds('adhkar');
  }

  Future<void> _tapItem(ExtendedAdhkarItem item) async {
    final current = StorageService.instance.getAdhkarProgress(item.id);
    if (current >= item.count) return;
    final next = current + 1;
    haptic(next == item.count);
    await StorageService.instance.setAdhkarProgress(item.id, next);
    if (mounted) setState(() {});
  }

  Future<void> _resetItem(ExtendedAdhkarItem item) async {
    haptic();
    await StorageService.instance.setAdhkarProgress(item.id, 0);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final filtered = allAdhkar.where((e) {
      if (_onlyFavs && !_favs.contains(e.id)) return false;
      if (_selectedCat != 'Dhammaan' && e.category != _selectedCat) return false;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        return e.title.toLowerCase().contains(q) ||
            e.translit.toLowerCase().contains(q) ||
            e.somali.toLowerCase().contains(q) ||
            e.english.toLowerCase().contains(q) ||
            normalizeArabic(e.arabic).contains(normalizeArabic(_query));
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Adkaarta'),
        actions: [
          IconButton(
            icon: Icon(_onlyFavs ? Icons.star_rounded : Icons.star_border_rounded),
            tooltip: 'Kuwii la jeclaaday',
            onPressed: () => setState(() => _onlyFavs = !_onlyFavs),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: 'Raadi dhikr...',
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
          SizedBox(
            height: 56,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              scrollDirection: Axis.horizontal,
              itemCount: adhkarCategories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = adhkarCategories[index];
                return ChoiceChip(
                  label: Text(cat),
                  selected: cat == _selectedCat,
                  selectedColor: gold.withValues(alpha: 0.35),
                  onSelected: (_) => setState(() => _selectedCat = cat),
                );
              },
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const JabraEmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'Wax lagama helin',
                    subtitle: 'Isku day eray kale ama qayb kale.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (context, index) =>
                        _buildCard(context, filtered[index]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(BuildContext context, ExtendedAdhkarItem item) {
    final current = StorageService.instance.getAdhkarProgress(item.id);
    final done = current >= item.count;
    final isFav = _favs.contains(item.id);
    final accent = accentColor(context);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: title + the two small actions.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(item.title, style: AppTextStyles.title(context)),
                ),
              ),
              IconButton(
                tooltip: 'Jecel',
                icon: Icon(
                  isFav ? Icons.star_rounded : Icons.star_border_rounded,
                  color: isFav ? gold : subColor(context),
                ),
                onPressed: () async {
                  await StorageService.instance
                      .toggleFavouriteId('adhkar', item.id);
                  setState(
                    () => _favs =
                        StorageService.instance.getFavouriteIds('adhkar'),
                  );
                },
              ),
              IconButton(
                tooltip: 'Eber ka dhig',
                icon: const Icon(Icons.refresh_rounded, size: 22),
                onPressed: () => _resetItem(item),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(
              item.arabic,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style: AppTextStyles.arabicAyah(context, fontSize: 22),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.translit,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    fontStyle: FontStyle.italic,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 10),
                Text(item.somali, style: AppTextStyles.body(context)),
                const SizedBox(height: 6),
                Text(item.english, style: AppTextStyles.caption(context)),
                const SizedBox(height: 10),
                Text(
                  'Tixraac: ${item.reference}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // One big, clearly labelled counter button instead of tapping the
          // whole card (which counted by accident while scrolling).
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: SizedBox(
              height: 48,
              child: done
                  ? FilledButton.icon(
                      onPressed: null,
                      icon: const Icon(Icons.check_circle_rounded),
                      label: Text('Waa dhammaaday  $current/${item.count}'),
                    )
                  : FilledButton.icon(
                      onPressed: () => _tapItem(item),
                      icon: const Icon(Icons.touch_app_rounded),
                      label: Text('Taabo si aad u tiriso  $current/${item.count}'),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
