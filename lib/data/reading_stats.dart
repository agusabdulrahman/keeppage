/// One day of reading, as returned by the `daily_reading_stats` view.
class DailyReading {
  const DailyReading(this.date, {this.minutes = 0, this.pages = 0});

  /// Local calendar day (time part ignored).
  final DateTime date;
  final int minutes;
  final int pages;
}

/// Number of weeks shown in the Statistik heatmap.
const int kHeatmapWeeks = 9;

/// Everything the Statistik page shows.
class ReadingStats {
  const ReadingStats({
    required this.streakDays,
    required this.bestStreakDays,
    required this.totalPages,
    required this.pagesThisWeek,
    required this.totalMinutes,
    required this.minutesPerDay,
    required this.heatmap,
  });

  /// Days in a row up to today (or yesterday, if today has no reading yet).
  final int streakDays;
  final int bestStreakDays;
  final int totalPages;
  final int pagesThisWeek;
  final int totalMinutes;

  /// Average over the days with any reading.
  final int minutesPerDay;

  /// 7 rows (Mon..Sun) × [kHeatmapWeeks] columns (oldest → this week),
  /// levels 0–4. Days after today are -1 (not drawn).
  final List<List<int>> heatmap;

  bool get isEmpty => totalMinutes == 0 && totalPages == 0;

  /// The design's sample numbers, shown when not signed in.
  static final ReadingStats sample = ReadingStats(
    streakDays: 14,
    bestStreakDays: 14,
    totalPages: 879,
    pagesThisWeek: 142,
    totalMinutes: 390,
    minutesPerDay: 55,
    heatmap: [
      for (var row = 0; row < 7; row++)
        [
          for (var col = 0; col < kHeatmapWeeks; col++)
            _sampleLevel(row * kHeatmapWeeks + col),
        ],
    ],
  );

  static int _sampleLevel(int i) =>
      (i * 7 + (i % 5) * 3) % 10 > 3 ? ((i * 3) % 4) + 1 : 0;

  /// Heatmap level for a day's minutes.
  static int levelFor(int minutes) => switch (minutes) {
    <= 0 => 0,
    < 15 => 1,
    < 30 => 2,
    < 60 => 3,
    _ => 4,
  };

  factory ReadingStats.from(
    List<DailyReading> days, {
    required DateTime today,
  }) {
    final t = _day(today);
    final byDay = <DateTime, DailyReading>{};
    for (final d in days) {
      final key = _day(d.date);
      final prev = byDay[key];
      byDay[key] = prev == null
          ? DailyReading(key, minutes: d.minutes, pages: d.pages)
          : DailyReading(
              key,
              minutes: prev.minutes + d.minutes,
              pages: prev.pages + d.pages,
            );
    }
    bool read(DateTime day) {
      final d = byDay[day];
      return d != null && (d.minutes > 0 || d.pages > 0);
    }

    // Current streak: today counts if read; otherwise start from yesterday.
    var cursor = read(t) ? t : _addDays(t, -1);
    var streak = 0;
    while (read(cursor)) {
      streak++;
      cursor = _addDays(cursor, -1);
    }

    final activeDays = byDay.keys.where(read).toList()..sort();
    var best = 0;
    var run = 0;
    DateTime? last;
    for (final d in activeDays) {
      run = (last != null && _addDays(last, 1) == d) ? run + 1 : 1;
      if (run > best) best = run;
      last = d;
    }

    final monday = _addDays(t, -(t.weekday - 1));
    var totalPages = 0;
    var totalMinutes = 0;
    var weekPages = 0;
    for (final d in byDay.values) {
      totalPages += d.pages;
      totalMinutes += d.minutes;
      if (!d.date.isBefore(monday) && !d.date.isAfter(t)) weekPages += d.pages;
    }

    final firstMonday = _addDays(monday, -7 * (kHeatmapWeeks - 1));
    final heatmap = [
      for (var row = 0; row < 7; row++)
        [
          for (var col = 0; col < kHeatmapWeeks; col++)
            () {
              final day = _addDays(firstMonday, col * 7 + row);
              if (day.isAfter(t)) return -1;
              return levelFor(byDay[day]?.minutes ?? 0);
            }(),
        ],
    ];

    return ReadingStats(
      streakDays: streak,
      bestStreakDays: best,
      totalPages: totalPages,
      pagesThisWeek: weekPages,
      totalMinutes: totalMinutes,
      minutesPerDay: activeDays.isEmpty
          ? 0
          : (totalMinutes / activeDays.length).round(),
      heatmap: heatmap,
    );
  }
}

DateTime _day(DateTime d) => DateTime.utc(d.year, d.month, d.day);

DateTime _addDays(DateTime d, int days) =>
    DateTime.utc(d.year, d.month, d.day + days);

/// "6.5" (hours, one decimal, no trailing ".0").
String hoursLabel(int minutes) {
  final h = minutes / 60;
  final s = h.toStringAsFixed(1);
  return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
}

/// Local date as `YYYY-MM-DD` for the `read_date` column.
String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Longest session that counts; a reader left open longer is capped.
const int kMaxSessionMinutes = 180;

/// What one reader visit adds to `reading_sessions`, or null when nothing
/// was read (opened and closed right away, no page turned).
({int minutes, int pages})? sessionFor({
  required Duration elapsed,
  required int startPage,
  required int endPage,
}) {
  final minutes = (elapsed.inSeconds / 60).round().clamp(0, kMaxSessionMinutes);
  final pages = endPage > startPage ? endPage - startPage : 0;
  if (minutes == 0 && pages == 0) return null;
  return (minutes: minutes, pages: pages);
}
