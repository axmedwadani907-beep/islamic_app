import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../data/duas_data.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../utils/arabic_utils.dart';
import '../widgets/common_widgets.dart';

class DuaPage extends StatefulWidget {
  const DuaPage({super.key});

  @override
  State<DuaPage> createState() => _DuaPageState();
}

class _DuaPageState extends State<DuaPage> {
  String _selectedCategory = 'Dhammaan';
  String _query = '';
  bool _onlyFavs = false;
  late Set<String> _favs;

  @override
  void initState() {
    super.initState();
    _favs = StorageService.instance.getFavouriteIds('duas');
  }

  @override
  Widget build(BuildContext context) {
    final filtered = allDuas.where((d) {
      if (_onlyFavs && !_favs.contains(d.id)) return false;
      if (_selectedCategory != 'Dhammaan' && d.category != _selectedCategory) {
        return false;
      }
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        return d.somali.toLowerCase().contains(q) ||
            d.english.toLowerCase().contains(q) ||
            d.translit.toLowerCase().contains(q) ||
            d.category.toLowerCase().contains(q) ||
            normalizeArabic(d.arabic).contains(normalizeArabic(_query));
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ducooyin'),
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
                hintText: 'Raadi duco...',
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
              itemCount: duaCategories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = duaCategories[index];
                return ChoiceChip(
                  label: Text(cat),
                  selected: cat == _selectedCategory,
                  selectedColor: gold.withValues(alpha: 0.35),
                  onSelected: (_) {
                    haptic();
                    setState(() => _selectedCategory = cat);
                  },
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

  Widget _buildCard(BuildContext context, ExtendedDua d) {
    final isFav = _favs.contains(d.id);
    final accent = accentColor(context);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              JabraStatusBadge(label: d.category, color: gold),
              const Spacer(),
              IconButton(
                tooltip: 'Jecel',
                icon: Icon(
                  isFav ? Icons.star_rounded : Icons.star_border_rounded,
                  color: isFav ? gold : subColor(context),
                ),
                onPressed: () async {
                  await StorageService.instance.toggleFavouriteId('duas', d.id);
                  setState(
                    () => _favs = StorageService.instance.getFavouriteIds('duas'),
                  );
                },
              ),
              IconButton(
                tooltip: 'Koobi',
                icon: const Icon(Icons.copy_rounded, size: 20),
                onPressed: () {
                  Clipboard.setData(
                    ClipboardData(
                      text:
                          '${d.arabic}\n${d.translit}\n${d.somali}\n(${d.reference})',
                    ),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Ducada waa la koobiyey'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: 'La wadaag',
                icon: const Icon(Icons.share_rounded, size: 20),
                onPressed: () {
                  Share.share(
                    '${d.arabic}\n\n${d.somali}\n${d.english}\n(${d.reference})',
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(
              d.arabic,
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
                  d.translit,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    fontStyle: FontStyle.italic,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 10),
                Text(d.somali, style: AppTextStyles.body(context)),
                const SizedBox(height: 6),
                Text(d.english, style: AppTextStyles.caption(context)),
                const SizedBox(height: 10),
                Text(
                  'Tixraac: ${d.reference}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
