class KnowledgeLesson {
  final String title;
  final String category;
  final String summary;
  final String details;

  const KnowledgeLesson({
    required this.title,
    required this.category,
    required this.summary,
    required this.details,
  });
}

class QuizQuestion {
  final String level;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  const QuizQuestion({
    required this.level,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });
}

const List<KnowledgeLesson> prophetStories = [
  KnowledgeLesson(
    title: 'Nabi Muxammad ﷺ (Siirada)',
    category: 'Siirada Nabiga ﷺ',
    summary:
        'Barashada nolosha, dacwada, akhlaaqda iyo taariikhda Rasuulka Alle ﷺ.',
    details:
        'Nabi Muxammad ﷺ waa Rasuulkii ugu dambeeyay ee Alle u soo diray aadanaha. Wuxuu ku dhashay magaalada Makkah, Sannadkii Maroodiga, qiyaastii 570 CE. Aabbihiis wuxuu ahaa Cabdullaahi bin Cabdul-Muddalib, hooyadiisna Aamina bint Wahab. Aabbihiis wuxuu geeriyooday ka hor dhalashadiisa, hooyadiisna waxay geeriyootay markii uu lix jir ahaa. Kadib waxaa daryeelay awoowgiis Cabdul-Muddalib, markii uu geeriyoodayna waxaa daryeelkiisa la wareegay adeerkiis Abuu Daalib. Dadka Makkah waxay u yaqaaneen Al-Amiin (qofka la aamini karo), sababtoo ah wuxuu ahaa qof run badan oo akhlaaq wanaagsan. Markii uu gaaray 40 jir, ayuu waxyigii ugu horreeyay ku helay Godka Xiraa, waxaana u yimid Malag Jibriil (CS), isagoo u keenay shantii aayadood ee ugu horreeyay ee Suuratul-Calaq (96:1-5). Wuxuu dadka ugu yeeray inay Alle keliya caabudaan, kana fogaadaan sanamyada iyo dulmiga. Wuxuu dacwada ka waday Makkah muddo 13 sano ah, isagoo la kulmay cadaadis iyo dhibaatooyin badan. Kadib wuxuu u hijrooday Madiina sanadkii 622 CE (1 Hijri), halkaas oo uu ka dhisay bulsho Muslim ah, kuna xoojiyay walaaltinimada, caddaaladda iyo wada noolaanshaha. Noloshiisa waxaa ka mid ahaa dhacdooyin waaweyn sida dagaalladii Badar, Uxud iyo Khandaq, heshiiskii Xudaybiya iyo furashadii Makkah. Sannadkii 10-aad ee Hijrada wuxuu gutay Xajkii Sagootinta, isagoo dadka kula dardaarmay caddaalad, walaaltinimo iyo ilaalinta xuquuqda dadka. Wuxuu geeriyooday magaalada Madiina sanadkii 11-aad ee Hijrada (632 CE), isagoo jira 63 sano. Casharrada ugu waaweyn ee Siiradiisa laga baranayo waa tawxiidka, run-sheegnimo, naxariis, sabir, cafis, caddaalad iyo akhlaaq wanaagsan.',
  ),
  KnowledgeLesson(
    title: 'Nabi Ibraahiim (CS)',
    category: 'Qisooyinka Nabiyada',
    summary:
        'Barashada nolosha, iimaanka, dacwada iyo imtixaannadii Nabi Ibraahiim (CS).',
    details:
        "Nabi Ibraahiim (CS) wuxuu ahaa mid ka mid ah rususha waaweyn ee Alle, waxaana lagu tilmaamay Khaliilullaah (saaxiibka Alle). Wuxuu dadka ugu yeeri jiray inay Alle keliya caabudaan, kana fogaadaan sanamyada. Wuxuu ku noolaa bulsho caabudaysay sanamyo, xiddigo iyo waxyaabo kale oo aan awood u lahayn inay wax abuuraan ama wax taraan. Wuxuu si xikmad leh ula hadlay aabbihiis Aazar, isagoo ku boorriyay inuu ka tago sanamyada oo Alle keliya caabudo, laakiin aabbihiis wuu diiday. Nabi Ibraahiim (CS) wuxuu burburiyay sanamyadii si uu dadkiisa ugu muujiyo awood la’aantooda. Markii dadkiisu caroodeen, waxay ku rideen dab weyn, laakiin Alle wuxuu dabkii ku amray inuu u noqdo qabow iyo nabad. Kadib wuxuu u hijrooday dhul kale si uu u sii wado dacwada Alle. Alle wuxuu siiyay carruur wanaagsan, oo ay ka mid ahaayeen Nabi Ismaaciil iyo Nabi Isxaaq (CS). Markii Alle ku imtixaamay inuu wiilkiisa Ismaaciil u huro, Ibraahiim iyo Ismaaciil labaduba waxay muujiyeen adeecid iyo sabir. Alle wuxuu beddelkii wiilka ku furtay allabari weyn. Nabi Ibraahiim (CS) iyo wiilkiisa Ismaaciil waxay dhiseen aasaaska Kacbada ee magaalada Makkah, waxayna Alle ka baryeen inuu camalkooda aqbalo. Ibraahiim (CS) wuxuu sidoo kale dadka ugu yeeray inay gutaan Xajka. Wuxuu ahaa tusaale weyn oo iimaan, tawxiid, sabir, adeecid iyo Alle talo saarasho ah. Qur'aanka Kariimka ah wuxuu si faahfaahsan uga warramay qisadiisa, gaar ahaan Suuratul-Baqarah (2:124-132), Suuratul-Anbiyaa (21:51-70), Suuratul-Maryam (19:41-50) iyo Suuratul-Saaffaat (37:99-111). Casharrada ugu waaweyn ee laga baranayo noloshiisa waa Alle keliya in la caabudo, xaqa lagu adkaysto, waalidka si wanaagsan loola hadlo, imtixaannada lagu sabro iyo amarka Alle la adeeco.",
  ),
  KnowledgeLesson(
    title: 'Nabi Muuse (CS)',
    category: 'Qisooyinka Nabiyada',
    summary:
        'Barashada nolosha, dacwada, mucjisooyinka iyo halgankii Nabi Muuse (CS) ee uu kula jiray Fircoon.',
    details:
        'Nabi Muuse (CS) wuxuu ahaa mid ka mid ah rususha waaweyn ee Alle, waxaana loo diray Fircoon iyo dadkiisii si uu ugu yeero inay Alle keliya caabudaan, una xoreeyo Banii Israa’iil dulmigii lagu hayay. Wuxuu ku dhashay xilli Fircoon uu amar ku bixiyay in la dilo wiilasha ka dhasha Banii Israa’iil. Hooyadiis, iyadoo Alle ku kalsoon, ayaa markii uu yaraa ku ridday sanduuq webiga, sida Alle u waxyooday. Sanduuqii waxaa helay reerkii Fircoon, xaaskii Fircoonna waxay codsatay inaan la dilin. Alle wuxuu sabab u yeelay in Nabi Muuse (CS) dib loogu celiyo hooyadiis si ay u nuujiso una daryeesho. Markii uu weynaaday, Nabi Muuse (CS) wuxuu si kama’ ah u dilay nin dagaal ku jiray, wuuna ka toobad keenay arrintaas. Markii uu ogaaday in la doonayo in la dilo, wuxuu ka baxay Masar, wuxuuna aaday dhulka Madyan. Halkaas ayuu kula kulmay laba gabdhood oo xoolahooda waraabinayay, wuxuuna caawiyay. Kadib wuxuu guursaday mid ka mid ah gabdhahaas, wuxuuna muddo ka shaqeeyay aabbahood agtiisa. Markii uu qoyskiisa la safrayay, wuxuu arkay dab, wuxuuna u dhaqaaqay dhanka buurta. Halkaas ayuu Alle kula hadlay, wuxuuna noqday nabi. Alle wuxuu siiyay mucjisooyin ay ka mid ahaayeen ushiisa oo isu beddeshay mas iyo gacantiisa oo iftiin noqotay. Wuxuu Alle ka baryay inuu walaalkiis Haaruun (CS) ka dhigo caawiye, ducadiisana Alle wuu aqbalay. Labadooduba waxay tageen Fircoon, waxayna ugu yeereen inuu Alle caabudo, Banii Israa’iilna xorriyaddooda siiyo. Fircoon wuu diiday, wuxuuna isku dayay inuu dadka ka dhaadhiciyo in Muuse yahay saaxir. Markii saaxiriintii Fircoon ay la tartameen, mucjisadii Nabi Muuse (CS) ayaa ka adkaatay sixirkoodii, saaxiriintiina waxay rumaysteen Alle. Kadib Alle wuxuu Nabi Muuse (CS) ku amray inuu habeenkii Banii Israa’iil la baxo. Fircoon iyo ciidankiisii ayaa daba galay, markii ay badda gaareenna Alle wuxuu Nabi Muuse (CS) ku amray inuu ushiisa ku dhufto badda. Baddii ayaa kala dillaacday, Muuse iyo dadkiisiina way badbaadeen, Fircoon iyo ciidankiisiina way qarqoomeen. Kadib Alle wuxuu Nabi Muuse (CS) siiyay Tawreed, wuxuuna u yeeray inuu buurta ku cibaadaysto. Markii uu maqnaa, qaar ka mid ah dadkiisii waxay sameysteen weyl ay caabudaan, taas oo uu si adag uga digay. Nabi Muuse (CS) wuxuu ahaa tusaale weyn oo iimaan, geesinimo, sabir, tawakkul iyo Alle adeecid ah. Casharrada ugu waaweyn ee laga baranayo qisadiisa waa in Alle la aamino, xaqa lagu adkaysto, dulmiga laga fogaado, dembiga laga toobad keeno, lana yeesho sabir marka imtixaan yimaado.',
  ),
  KnowledgeLesson(
    title: 'Nabi Yuusuf (CS)',
    category: 'Qisooyinka Nabiyada',
    summary:
        'Barashada qisada Nabi Yuusuf (CS), sabirkiisa, imtixaannadiisa, cafiskiisa iyo sida Alle u maamuusay.',
    details:
        'Nabi Yuusuf (CS) wuxuu ahaa wiilkii Nabi Yacquub (CS), waxaana lagu yaqaanay qurux, akhlaaq wanaagsan, sabir iyo Alle ka cabsi. Markii uu yaraa ayuu aabbihiis u sheegay riyo uu ku arkay kow iyo toban xiddigood, qorraxda iyo dayaxa oo u sujuudaya. Aabbihiis wuxuu kula dardaarmay inuusan riyada u sheegin walaalihiis, si aysan xaasidnimo ugu qaadin. Walaalihiis ayaa ka masayray jacaylka aabbahood u qabo, waxayna ku heshiiyeen inay ka takhalusaan. Waxay ku rideen ceel, kadibna waxay aabbahood u keeneen shaarkiisii oo dhiig been ah lagu mariyay, iyagoo ku andacooday in yey cuntay. Nabi Yacquub (CS) wuxuu muujiyay sabir, wuxuuna arrinta u dhiibtay Alle. Koox safar ah ayaa ceelka ka helay Nabi Yuusuf (CS), waxayna geeyeen Masar, halkaas oo lagu iibiyay. Wuxuu ku koray guriga nin xil sare ka hayay Masar. Markii uu weynaaday, waxaa la kulmay imtixaan adag oo ku saabsan ilaalinta dhowrsanaantiisa, laakiin wuxuu doortay inuu Alle adeeco kana fogaado dembiga. Kadib waxaa loo xiray xabsi iyadoo aanu dembi gelin. Intii uu xabsiga ku jiray, Alle wuxuu siiyay awood uu ku fasiro riyooyinka. Wuxuu fasiray riyooyinkii laba maxbuus, markii dambena wuxuu fasiray riyadii boqorkii Masar ee ku saabsanayd toddobada sac ee buurbuuran iyo toddobada sac ee caatada ah, iyo toddobada sabuul ee cagaaran iyo toddobada kale ee qalalan. Wuxuu sharxay in toddoba sano oo barwaaqo ah ay ku xigi doonaan toddoba sano oo abaar ah, wuxuuna soo jeediyay in cuntada la kaydsado. Boqorkii ayaa xaqiijiyay daahirnimadiisa, wuxuuna u dhiibay xilka maamulidda kaydka dalka. Markii abaartu dhacday, walaalihiis ayaa Masar u yimid si ay cunto u raadsadaan, balse markii hore ma aysan aqoonsan. Ugu dambayn ayuu isu sheegay, wuxuuna cafiyay walaalihiis isagoo aan ka aargoosan. Wuxuu sidoo kale u yeeray aabbihiis Nabi Yacquub (CS) iyo qoyskiisa si ay Masar ugu yimaadaan. Markii qoyskiisu yimaadeen, riyadii yaraantiisa ayaa rumowday. Nabi Yuusuf (CS) wuxuu u mahadnaqay Alle, wuxuuna qiray in Alle uu si wanaagsan uga soo saaray xabsiga, una mideeyay qoyskiisa. Qisadiisu waxay tusaale u tahay sabir, dhowrsanaan, cafis, tawakkul iyo kalsoonida Alle. Casharrada ugu waaweyn ee laga baranayo noloshiisa waa in aan xaasidnimo la yeelan, dembiga laga fogaado, dhibaatada lagu sabro, dadka la cafiyo, laguna kalsoonaado in Alle mar kasta leeyahay qorshe xikmad leh.',
  ),
  KnowledgeLesson(
    title: 'Nabi Ciise (CS)',
    category: 'Qisooyinka Nabiyada',
    summary:
        'Barashada qisada Nabi Ciise (CS), dhalashadiisii mucjisada ahayd, mucjisooyinkiisii, farriintiisii iyo sida Alle u kor yeelay.',
    details: '''
Nabi Ciise bin Maryam (CS) wuxuu ahaa mid ka mid ah rususha waaweyn ee Alle. Alle wuxuu u doortay inuu dadka ugu yeero cibaadada Alle keliya.

1. Hooyadiis Maryam (CS)

Maryam (CS) waxay ahayd haweeney wanaagsan oo Alle doortay oo daahir ka dhigay. Malag ayaa ugu bishaareeyay inay dhali doonto wiil sharaf leh oo magaciisu yahay Masiix Ciise bin Maryam.

2. Dhalashadii Nabi Ciise (CS)

Nabi Ciise (CS) wuxuu ku dhashay mucjiso, isagoo aan lahayn aabbe. Alle wuxuu ku abuuray amarkiisa. Markii Maryam ay la timid ilmaha, dadkii qaar ayaa su'aalo ka keenay arrintaas.

Alle wuxuu siiyay Nabi Ciise (CS) mucjisada inuu isagoo ilmo yar ah ka hadlo. Wuxuu yiri inuu yahay addoonkii Alle, lana siiyay Kitaabka iyo nabinimada.

3. Farriintiisii

Markii uu weynaaday, Alle wuxuu u diray Banii Israa'iil. Wuxuu ugu yeeray inay Alle keliya caabudaan, kana fogaadaan shirkiga.

Alle wuxuu siiyay Nabi Ciise (CS) Injiilka, kaas oo ahaa hanuun iyo nuur.

Wuxuu kaloo xaqiijiyay Tawraad ka horreysay.

4. Mucjisooyinkii Nabi Ciise (CS)

Alle wuxuu Nabi Ciise (CS) siiyay mucjisooyin waaweyn, dhammaantoodna waxay ku dhaceen idanka Alle:

- Wuxuu dhoobo ka samayn jiray wax u eg shimbir, dabadeedna waxay noqon jirtay shimbir idanka Alle.
- Wuxuu bogsiin jiray qofka indho la'aanta ah ee dhashay.
- Wuxuu bogsiin jiray dadka qaba cudurka baraska.
- Wuxuu soo noolayn jiray dadka dhintay idanka Alle.
- Wuxuu dadka uga warrami jiray waxa ay cunaan iyo waxa ay guryahooda ku kaydsadaan.

Mucjisooyinkaas waxay ahaayeen calaamado muujinaya awoodda Alle, mana ahayn awood uu Nabi Ciise iskiis u lahaa.

5. Xertiisii

Nabi Ciise (CS) wuxuu lahaa xertii taageertay farriintiisa. Markii uu weydiiyay cidda u hiilinaysa diinta Alle, xertiisii waxay sheegeen inay yihiin kuwa Alle rumaysan oo u hoggaansan.

6. Miiskii Samada

Xertiisii waxay Nabi Ciise (CS) ka codsadeen in Alle samada uga soo dejiyo miis cunto ah. Nabi Ciise wuxuu Alle ka baryay arrintaas, wuxuuna uga digay inay mahadnaqaan oo Alle ka cabsadaan.

Alle wuxuu qisadan ku sheegay Suuradda Al-Maa'idah.

7. Sida Alle u badbaadiyay

Qaar ka mid ah dadkii waxay doonayeen inay Nabi Ciise (CS) dilaan. Laakiin Qur'aanku wuxuu caddeeyay inaan la dilin, lana salbin, balse Alle kor u qaaday.

Qur'aanku si faahfaahsan uma sheegin qofka loo ekaysiiyay Nabi Ciise ama sida saxda ah ee dhacdadu u dhacday. Sidaas darteed faahfaahintaas looma qaadan karo xaqiiqo la hubo.

8. Soo degistiisa mustaqbalka

Axkaamta Islaamka iyo axaadiista saxiixa ah waxay sheegayaan in Nabi Ciise (CS) uu soo degi doono dhammaadka adduunka. Arrintan waxaa laga helayaa axaadiis saxiix ah, sida Saxiix Al-Bukhaari iyo Saxiix Muslim.

9. Casharrada laga baranayo

- In Alle keliya la caabudo.
- In awoodda mucjisooyinku ay Alle ka timaaddo.
- In waalidka wanaagsan la ixtiraamo.
- In sabirka iyo tawakkulka Alle muhiim yihiin.
- In qofku ku adkaysto xaqa.
- In aan Nabi Ciise (CS) loo nisbayn ilaahnimo, balse uu ahaa addoon iyo rasuul Alle.

Aayadaha Qur'aanka ee qisadan:

- Suuradda Aali Cimraan: 3:42–59
- Suuradda Maryam: 19:16–36
- Suuradda Al-Maa'idah: 5:110–120
- Suuradda An-Nisaa: 4:157–158
- Suuradda As-Saff: 61:6

''',
  ),
];

const List<KnowledgeLesson> islamicLessons = [
  KnowledgeLesson(
    title: 'Shanta Tiir ee Islaamka',
    category: 'Tiirarka Islaamka',
    summary: 'Shahaadada, Salaadda, Zakada, Soonka, iyo Xajka.',
    details:
        '1. Shahaadada (Ash-hadu allaa ilaaha illallaah wa ash-hadu anna Muxammadan rasuulullaah).\n2. Salaadda (5 salaadood maalintii).\n3. Zakada (bixinta xaqqa masaakiinta ee hantida gaadhay Nisaab).\n4. Soonka bisha Ramadaan.\n5. Xajka Baytka Allah qofkii awoodda leh.',
  ),
  KnowledgeLesson(
    title: 'Lixda Tiir ee Iimaanka',
    category: 'Caqiidada',
    summary:
        'Rumeeynta Allah, Malaa\'igta, Kutubta, Rasuullada, Qiyaamaha & Qadarka.',
    details:
        'Qofka Muslimka ah wuxuu rumeeyaa: (1) Allah kaligiis, (2) Malaa\'igtiisa, (3) Kutubtii uu soo dejiyay, (4) Rasuulladiisa, (5) Maalinta Aakhiro, iyo (6) Qadarka khayrkiisa iyo sharkiisa.',
  ),
  KnowledgeLesson(
    title: 'Waysada (Wudu) & Qubayska (Ghusl)',
    category: 'Fiqhiga Cibaadada',
    summary: 'Shuruudaha daahirnimada kahor salaadda.',
    details:
        'Waysada waxaa ka mid ah: Niyada, wejiga oo la maydho, gacmaha ilaa xusulka, madaxa oo la masaxo, iyo lugaha ilaa anqowga. Qubayska (Ghusl) wuxuu waajib noqdaa janaabada kadib, iyo marka xaydka ama dhalmada (nifaas) la nadiifo.',
  ),
  KnowledgeLesson(
    title: 'Salaadda, Soonka, Zakada & Xajka',
    category: 'Cibaadada',
    summary: 'Fahamka guud ee cibaadooyinka waaweyn.',
    details:
        'Salaaddu waa tiirka diinta; Soonku wuxuu tababaraa taqwada; Zakadu waxay nadiifisaa hantida; Xajkuna wuxuu mideeyaa Muslimiinta caalamka.',
  ),
  KnowledgeLesson(
    title: 'Akhlaaqda Islaamka & Xalaasha/Xaaraanta',
    category: 'Akhlaaqda',
    summary: 'Runta, baarrinimada waalidka, iyo ka fogaanshaha xaaraanta.',
    details:
        'Islaamku wuxuu ina farayaa runta, amaanada, naxariista, baarrinimada waalidka, iyo in aan ku noolaanno xalaasha kana fogaanno ribada, beenta, iyo xumaanta.',
  ),
];

const List<QuizQuestion> quizQuestions = [
  QuizQuestion(
    level: 'Bilow',
    question: 'Imisa Suuradood ayuu ka kooban yahay Quraanka Kariimka?',
    options: ['110', '114', '120', '99'],
    correctIndex: 1,
    explanation: 'Quraanka Kariimku wuxuu ka kooban yahay 114 Suuradood.',
  ),
  QuizQuestion(
    level: 'Bilow',
    question: 'Suuraddee loogu yeedhaa "Hooyada Quraanka" (Ummul Quraan)?',
    options: ['Al-Baqarah', 'Al-Faatixa', 'Al-Ikhlaas', 'Yaasiin'],
    correctIndex: 1,
    explanation:
        'Al-Faatixa waa suuradda koowaad ee Quraanka waxaana lagu akhriyaa rakcad kasta oo salaad ah.',
  ),
  QuizQuestion(
    level: 'Bilow',
    question:
        'Run ama Been: Soonka bisha Ramadaan waa mid ka mid ah Shanta Tiir ee Islaamka.',
    options: ['Run', 'Been'],
    correctIndex: 0,
    explanation: 'Haa, soonka Ramadaan waa tiirka afraad ee Islaamka.',
  ),
  QuizQuestion(
    level: 'Dhexe',
    question: 'Suuraddee aan ku bilaaban "Bismillaahir Raxmaanir Raxiim"?',
    options: ['Al-Anfaal', 'At-Tawbah', 'Al-Kahf', 'Al-Mulk'],
    correctIndex: 1,
    explanation: 'Suuradda 9-aad (At-Tawbah) ma laha Bismillah bilowgeeda.',
  ),
  QuizQuestion(
    level: 'Dhexe',
    question:
        'Waa maxay boqolkiiba inta laga bixiyo Zakada hantida gaadhay Nisaabka ee sannad joogtay?',
    options: ['1%', '2.5%', '5%', '10%'],
    correctIndex: 1,
    explanation:
        'Zakada lacagta, dahabka, qalinka, iyo ganacsiga waa 2.5% (1/40).',
  ),
  QuizQuestion(
    level: 'Sare',
    question:
        'Waa imisa garaam oo dahab ah qiyaasta Nisaabka dahabka (inta badan culimada)?',
    options: ['50g', '85g', '120g', '200g'],
    correctIndex: 1,
    explanation:
        'Nisaabka dahabka waxaa lagu qiyaasaa 85 garaam oo dahab saafi ah (qiyaastii 20 mithqaal).',
  ),
];
