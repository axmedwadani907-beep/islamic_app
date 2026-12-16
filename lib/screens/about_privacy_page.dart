import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class AboutPrivacyPage extends StatelessWidget {
  const AboutPrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ku Saabsan & Sirta (Privacy)')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'JABRA ISLAMIC APP (v3.0)',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: inkColor(context),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Barnaamij Islaami ah oo loogu talagalay Quraanka, Salaadda, Qiblada, Adkaarta, Ducooyinka, Aqoonta Islaamka, Ramadaanka, iyo Xisaabinta Zakada.',
                  style: TextStyle(color: subColor(context), height: 1.5),
                ),
              ],
            ),
          ),
          const SectionTitle('Siyaasadda Sirta (Privacy Policy)'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _item(
                  context,
                  '1. Xogtaada Adiga Ayaa Leh',
                  'Dhammaan xogtaada (bookmarks, salaadaha la tukaday, sadaqada, iyo dejinta) waxaa lagu kaydiyaa taleefankaaga gudihiisa oo keliya. Ma jirto xog loo diro server dibadda ah.',
                ),
                const Divider(height: 20),
                _item(
                  context,
                  '2. Ogolaanshaha Goobta (Location)',
                  'GPS waxaa loo isticmaalaa oo keliya in lagu xisaabiyo waqtiyada salaadda iyo jiheynta Qiblada. Haddii aad diido, waxaad dooran kartaa magaalo gacanta ah.',
                ),
                const Divider(height: 20),
                _item(
                  context,
                  '3. Ogolaanshaha Ogeysiisyada',
                  'Waxaa loo isticmaalaa xusuusinta Aadaanka, Adkaarta Subaxda & Fiidka, iyo 90 Maalin Challenge.',
                ),
                const Divider(height: 20),
                _item(
                  context,
                  '4. Xaqiijinta Diinta & Culimada',
                  'Qoraallada Quraanka waxaa laga soo qaadaa AlQuran Cloud (quran-uthmani & so.abduh). Axaadiista, ducooyinka, iyo xisaabinta Zakada waa in mar walba lala tashado culimada marka la joogo xaalado gaar ah.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _item(BuildContext context, String title, String body) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: inkColor(context),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          body,
          style: TextStyle(
            fontSize: 13,
            height: 1.45,
            color: subColor(context),
          ),
        ),
      ],
    );
  }
}
