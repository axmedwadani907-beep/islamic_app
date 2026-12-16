class Dhikr {
  final String arabic;
  final String name;
  final String meaning;
  final int target;

  const Dhikr(this.arabic, this.name, this.meaning, this.target);
}

class Verse {
  final String arabic;
  final String meaning;
  final String ref;

  const Verse(this.arabic, this.meaning, this.ref);
}

class Dua {
  final String category;
  final String arabic;
  final String translit;
  final String meaning;

  const Dua(this.category, this.arabic, this.translit, this.meaning);
}

class AdhkarItem {
  final String id;
  final String title;
  final String arabic;
  final String translit;
  final String meaning;
  final int count;

  const AdhkarItem({
    required this.id,
    required this.title,
    required this.arabic,
    required this.translit,
    required this.meaning,
    required this.count,
  });
}

class SurahInfo {
  final int number;
  final String name;
  final String arabicName;
  final int ayahs;
  final String revelationType;

  const SurahInfo(
    this.number,
    this.name,
    this.arabicName,
    this.ayahs,
    this.revelationType,
  );
}

class AyahItem {
  final int numberInSurah;
  final int globalNumber;
  final String arabic;
  final String somali;
  final int page;
  final int juz;
  final int hizbQuarter;

  const AyahItem({
    required this.numberInSurah,
    this.globalNumber = 0,
    required this.arabic,
    required this.somali,
    this.page = 0,
    this.juz = 0,
    this.hizbQuarter = 0,
  });

  Map<String, dynamic> toJson() => {
        'n': numberInSurah,
        'g': globalNumber,
        'ar': arabic,
        'so': somali,
        if (page > 0) 'p': page,
        if (juz > 0) 'j': juz,
        if (hizbQuarter > 0) 'h': hizbQuarter,
      };

  factory AyahItem.fromJson(Map<String, dynamic> json) => AyahItem(
        numberInSurah: json['n'] as int,
        globalNumber: (json['g'] as int?) ?? 0,
        arabic: json['ar'] as String,
        somali: json['so'] as String,
        page: (json['p'] as int?) ?? 0,
        juz: (json['j'] as int?) ?? 0,
        hizbQuarter: (json['h'] as int?) ?? 0,
      );
}

class QariInfo {
  final String id;
  final String name;
  final String style;

  const QariInfo({
    required this.id,
    required this.name,
    required this.style,
  });
}

class QuranBookmark {
  final int surahNumber;
  final int ayahNumber;
  final String note;
  final String createdAt;

  const QuranBookmark({
    required this.surahNumber,
    required this.ayahNumber,
    required this.note,
    required this.createdAt,
  });
}

class QuranSearchHit {
  final int surahNumber;
  final String surahName;
  final int ayahNumber;
  final String arabic;
  final String translation;

  const QuranSearchHit({
    required this.surahNumber,
    required this.surahName,
    required this.ayahNumber,
    required this.arabic,
    required this.translation,
  });
}

class CityLocation {
  final String id;
  final String name;
  final String country;
  final double latitude;
  final double longitude;

  const CityLocation({
    required this.id,
    required this.name,
    required this.country,
    required this.latitude,
    required this.longitude,
  });
}

class IslamicEvent {
  final int month;
  final int day;
  final String name;

  const IslamicEvent(this.month, this.day, this.name);
}

class UpcomingEvent {
  final IslamicEvent event;
  final DateTime date;
  final int daysAway;

  const UpcomingEvent(this.event, this.date, this.daysAway);
}
