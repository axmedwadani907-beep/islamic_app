import 'package:flutter/material.dart';

import '../services/database_service.dart';
import '../theme/app_theme.dart';
import '../utils/hijri_utils.dart';
import '../widgets/common_widgets.dart';

double calculateZakat({
  required double cashAndSavings,
  required double goldValue,
  required double silverValue,
  required double businessInventory,
  required double liabilities,
  required double nisabThreshold,
}) {
  final net = (cashAndSavings +
          goldValue +
          silverValue +
          businessInventory -
          liabilities)
      .clamp(0.0, double.infinity);
  if (net < nisabThreshold) return 0.0;
  return net * 0.025;
}

class ZakatSadaqahPage extends StatefulWidget {
  const ZakatSadaqahPage({super.key});

  @override
  State<ZakatSadaqahPage> createState() => _ZakatSadaqahPageState();
}

class _ZakatSadaqahPageState extends State<ZakatSadaqahPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Zakat controllers
  final _cashCtrl = TextEditingController();
  final _goldCtrl = TextEditingController();
  final _silverCtrl = TextEditingController();
  final _bizCtrl = TextEditingController();
  final _debtCtrl = TextEditingController();
  // No default price: any hardcoded gold/silver price goes stale and would
  // silently decide whether zakat is due. The user enters today's price.
  final _pricePerGramCtrl = TextEditingController();
  bool _useSilverNisab = false;

  // Sadaqah
  List<Map<String, dynamic>> _sadaqahLogs = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadSadaqah();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _cashCtrl.dispose();
    _goldCtrl.dispose();
    _silverCtrl.dispose();
    _bizCtrl.dispose();
    _debtCtrl.dispose();
    _pricePerGramCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSadaqah() async {
    final rows = await DatabaseService.instance.getSadaqahLogs();
    if (mounted) setState(() => _sadaqahLogs = rows);
  }

  double _val(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0.0;

  Future<void> _addSadaqahDialog() async {
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Diiwaangeli Sadaqo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amtCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Lacagta (USD)'),
            ),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: 'Faahfaahin (ikhtiyaari)'),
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
    if (ok == true) {
      final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
      if (amt > 0) {
        await DatabaseService.instance.addSadaqah(
          amount: amt,
          currency: 'USD',
          note: noteCtrl.text.trim(),
          dateKey: dateKey(DateTime.now()),
        );
        _loadSadaqah();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final grams = _useSilverNisab ? 595.0 : 85.0;
    final pricePerGram = _val(_pricePerGramCtrl);
    final nisab = grams * pricePerGram;
    final priceEntered = pricePerGram > 0;
    final zakatDue = !priceEntered
        ? 0.0
        : calculateZakat(
      cashAndSavings: _val(_cashCtrl),
      goldValue: _val(_goldCtrl),
      silverValue: _val(_silverCtrl),
      businessInventory: _val(_bizCtrl),
      liabilities: _val(_debtCtrl),
      nisabThreshold: nisab,
    );

    final totalSadaqah = _sadaqahLogs.fold<double>(
      0.0,
      (sum, row) => sum + ((row['amount'] as num?)?.toDouble() ?? 0.0),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Zakada & Sadaqada'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: gold,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Xisaabiyaha Zakada'),
            Tab(text: 'Diiwaanka Sadaqada'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // TAB 1: ZAKAT CALCULATOR
          ListView(
            padding: const EdgeInsets.all(18),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        _useSilverNisab
                            ? 'Nisaabka Qalinka (595g)'
                            : 'Nisaabka Dahabka (85g)',
                      ),
                      subtitle: Text('Nisaabka hadda: \$${nisab.toStringAsFixed(2)}'),
                      value: _useSilverNisab,
                      onChanged: (v) {
                        setState(() {
                          _useSilverNisab = v;
                          _pricePerGramCtrl.clear();
                        });
                      },
                    ),
                    TextField(
                      controller: _pricePerGramCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        helperText: 'Geli qiimaha suuqa ee maanta',
                        labelText: _useSilverNisab
                            ? 'Qiimaha 1g Qalin ah (USD)'
                            : 'Qiimaha 1g Dahab ah (USD)',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AppCard(
                child: Column(
                  children: [
                    _numField(_cashCtrl, 'Lacagta gacanta & bangiga (USD)'),
                    _numField(_goldCtrl, 'Qiimaha Dahabka la haysto (USD)'),
                    _numField(_silverCtrl, 'Qiimaha Qalinka la haysto (USD)'),
                    _numField(_bizCtrl, 'Alaabta ganacsiga (Inventory) (USD)'),
                    _numField(_debtCtrl, 'Deynta lagugu leeyahay (USD)'),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [darkGreen, emerald]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Zakada Kugu Waajibtay (2.5%)',
                      style: TextStyle(color: gold, fontSize: 14),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '\$${zakatDue.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      !priceEntered
                          ? 'Marka hore geli qiimaha maanta ee 1 garaam.'
                          : zakatDue > 0
                              ? 'Hantidaadu way gaadhay Nisaabka (haddii ay sannad Hijri ah joogtay).'
                              : 'Hantidaadu weli ma gaadhin Nisaabka.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Fiiro gaar ah: Xisaabiyahan waa kaaliyaha qiyaasta (2.5% marka hantidu gaadho Nisaab sannad Hijri ah). Hantida ganacsiga, saamiyada, iyo xaaladaha gaarka ah kala tasho caalim diineed oo aqoon u leh Fiqhiga Zakada.',
                style: TextStyle(fontSize: 12, color: subColor(context)),
              ),
            ],
          ),

          // TAB 2: SADAQAH TRACKER
          ListView(
            padding: const EdgeInsets.all(18),
            children: [
              AppCard(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Wadarta Sadaqada',
                          style: TextStyle(fontSize: 12, color: subColor(context)),
                        ),
                        Text(
                          '\$${totalSadaqah.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: inkColor(context),
                          ),
                        ),
                      ],
                    ),
                    FilledButton.icon(
                      onPressed: _addSadaqahDialog,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Ku dar'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (_sadaqahLogs.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Weli wax sadaqo ah ma aadan diiwaangelin.',
                      style: TextStyle(color: subColor(context)),
                    ),
                  ),
                )
              else
                for (final row in _sadaqahLogs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      child: Row(
                        children: [
                          const Icon(Icons.volunteer_activism, color: emerald),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '\$${(row['amount'] as num).toStringAsFixed(2)} ${row['currency']}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: inkColor(context),
                                  ),
                                ),
                                Text(
                                  '${row['date_key']} ${(row['note'] as String).isNotEmpty ? "• ${row['note']}" : ""}',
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
                                  .deleteSadaqah(row['id'] as int);
                              _loadSadaqah();
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _numField(TextEditingController ctrl, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}
