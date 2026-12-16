import '../data/islamic_data.dart';
import '../models/islamic_models.dart';

const List<String> gregorianMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Returns the day of the year, starting from 1.
int dayOfYear(DateTime d) {
  final start = DateTime.utc(d.year, 1, 1);
  final current = DateTime.utc(d.year, d.month, d.day);

  return current.difference(start).inDays + 1;
}

String fmtDate(DateTime d) =>
    '${d.day} ${gregorianMonths[d.month - 1].substring(0, 3)} ${d.year}';

String fmtTime(DateTime d) {
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final min = d.minute.toString().padLeft(2, '0');
  final period = d.hour >= 12 ? 'PM' : 'AM';

  return '$hour:$min $period';
}

String greeting() {
  final h = DateTime.now().hour;

  if (h < 12) return 'Subax wanaagsan';
  if (h < 17) return 'Galab wanaagsan';
  if (h < 20) return 'Fiid wanaagsan';

  return 'Habeen wanaagsan';
}

/// Returns the current challenge day.
/// Returns 0 when the challenge has not started.
int currentChallengeDay(DateTime? start) {
  if (start == null) return 0;

  final s = DateTime.utc(start.year, start.month, start.day);

  final now = DateTime.now();
  final today = DateTime.utc(now.year, now.month, now.day);

  return today.difference(s).inDays + 1;
}

/// Calculates the current consecutive completion streak.
int computeStreak(Set<int> completed, DateTime? start) {
  var day = currentChallengeDay(start);

  if (day <= 0) return 0;

  // If today is not completed, count from yesterday.
  if (!completed.contains(day)) {
    day--;
  }

  var streak = 0;

  while (day >= 1 && completed.contains(day)) {
    streak++;
    day--;
  }

  return streak;
}

/// Converts a Gregorian date to a tabular Islamic calendar date.
///
/// Returns [day, month, year].
/// offsetDays can be used to adjust the calculated Hijri date.
List<int> hijriDate(DateTime date, {int offsetDays = 0}) {
  final adjusted = date.add(Duration(days: offsetDays));

  final utc = DateTime.utc(
    adjusted.year,
    adjusted.month,
    adjusted.day,
  );

  // Julian Day Number at 00:00 UTC.
  // Using integer arithmetic avoids unnecessary floating-point precision.
  final jd = (utc.millisecondsSinceEpoch ~/ 86400000) + 2440588;

  var l = jd - 1948440 + 10632;

  final n = ((l - 1) / 10631).floor();

  l = l - 10631 * n + 354;

  final j = ((10985 - l) / 5316).floor() * ((50 * l / 17719).floor()) +
      (l / 5670).floor() * ((43 * l / 15238).floor());

  l = l -
      ((30 - j) / 15).floor() * ((17719 * j / 50).floor()) -
      (j / 16).floor() * ((15238 * j / 43).floor()) +
      29;

  final month = (24 * l / 709).floor();

  final day = l - (709 * month / 24).floor();

  final year = 30 * n + j - 30;

  return [
    day,
    month.clamp(1, 12).toInt(),
    year,
  ];
}

String hijriText(List<int> h) {
  if (h.length < 3 || h[1] < 1 || h[1] > 12) {
    return 'Invalid Hijri date';
  }

  return '${h[0]} ${hijriMonths[h[1] - 1]} ${h[2]} AH';
}

/// Finds an Islamic event by Hijri month and day.
IslamicEvent? eventFor(int month, int day) {
  for (final event in islamicEvents) {
    if (event.month == month && event.day == day) {
      return event;
    }
  }

  return null;
}

/// Returns upcoming Islamic events.
List<UpcomingEvent> upcomingEvents({
  int count = 3,
  int offsetDays = 0,
}) {
  if (count <= 0) return [];

  final now = DateTime.now();

  final result = <UpcomingEvent>[];

  for (var i = 0; i < 400 && result.length < count; i++) {
    final date = DateTime(
      now.year,
      now.month,
      now.day + i,
    );

    final hijri = hijriDate(
      date,
      offsetDays: offsetDays,
    );

    final event = eventFor(
      hijri[1],
      hijri[0],
    );

    if (event != null) {
      result.add(
        UpcomingEvent(event, date, i),
      );
    }
  }

  return result;
}

/// Returns a user-friendly countdown text.
String daysAwayText(int n) {
  if (n <= 0) return 'Maanta';
  if (n == 1) return 'Berri';

  return '$n maalmood';
}
