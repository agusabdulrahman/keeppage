import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/data/reading_stats.dart';

void main() {
  // Monday 21 Dec 2026.
  final today = DateTime(2026, 12, 21);
  DailyReading day(int daysAgo, int minutes, [int pages = 0]) => DailyReading(
    DateTime(2026, 12, 21 - daysAgo),
    minutes: minutes,
    pages: pages,
  );

  test('counts the current streak and the best one', () {
    final s = ReadingStats.from([
      day(0, 20, 10),
      day(1, 30, 12),
      day(2, 5, 1),
      // gap on day 3
      day(4, 10),
      day(5, 10),
      day(6, 10),
      day(7, 10),
    ], today: today);
    expect(s.streakDays, 3);
    expect(s.bestStreakDays, 4);
    expect(s.totalPages, 23);
    expect(s.totalMinutes, 95);
    expect(s.minutesPerDay, 14); // 95 / 7 active days
  });

  test('streak still counts when today has no reading yet', () {
    final s = ReadingStats.from([day(1, 10), day(2, 10)], today: today);
    expect(s.streakDays, 2);
    expect(ReadingStats.from([day(2, 10)], today: today).streakDays, 0);
  });

  test('sums several sessions on the same day', () {
    final s = ReadingStats.from([day(0, 10, 3), day(0, 25, 4)], today: today);
    expect(s.totalPages, 7);
    expect(s.heatmap[0].last, ReadingStats.levelFor(35));
  });

  test('pages this week start on Monday', () {
    // Today is Monday: yesterday (Sunday) belongs to last week.
    final s = ReadingStats.from([day(0, 5, 8), day(1, 5, 50)], today: today);
    expect(s.pagesThisWeek, 8);
  });

  test('heatmap is 7 x 9 with future days hidden', () {
    final s = ReadingStats.from([day(0, 90)], today: today);
    expect(s.heatmap, hasLength(7));
    expect(s.heatmap.every((r) => r.length == kHeatmapWeeks), isTrue);
    // Monday (today) is the last column, row 0; Tue..Sun are in the future.
    expect(s.heatmap[0].last, 4);
    expect(s.heatmap[1].last, -1);
    expect(s.heatmap[6].last, -1);
    expect(s.heatmap[6][kHeatmapWeeks - 2], 0);
  });

  test('a reader visit becomes a session only if something was read', () {
    expect(
      sessionFor(
        elapsed: const Duration(seconds: 20),
        startPage: 5,
        endPage: 5,
      ),
      isNull,
    );
    expect(
      sessionFor(
        elapsed: const Duration(seconds: 20),
        startPage: 5,
        endPage: 7,
      ),
      (minutes: 0, pages: 2),
    );
    expect(
      sessionFor(
        elapsed: const Duration(minutes: 12, seconds: 40),
        startPage: 9,
        endPage: 3,
      ),
      (minutes: 13, pages: 0),
    );
    expect(
      sessionFor(elapsed: const Duration(hours: 9), startPage: 1, endPage: 2),
      (minutes: kMaxSessionMinutes, pages: 1),
    );
  });

  test('labels', () {
    expect(hoursLabel(390), '6.5');
    expect(hoursLabel(120), '2');
    expect(isoDate(DateTime(2026, 1, 5)), '2026-01-05');
    expect(ReadingStats.levelFor(0), 0);
    expect(ReadingStats.levelFor(14), 1);
    expect(ReadingStats.levelFor(60), 4);
  });
}
