import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/data/epub/highlight_ranges.dart';

void main() {
  Passage passage(String quote, {double at = 0, Color color = Colors.amber}) =>
      (quote: quote, fraction: at, color: color);

  test('colours a sentence inside one paragraph', () {
    final runs = colorRuns(['Satu dua tiga.'], [passage('dua')]);
    expect(runs.single.single, (start: 5, end: 8, color: Colors.amber));
  });

  test('colours a selection that joins two paragraphs', () {
    final runs = colorRuns(['Satu dua.', 'Tiga empat.'], [passage('dua.Tiga')]);
    expect(runs[0].single, (start: 5, end: 9, color: Colors.amber));
    expect(runs[1].single, (start: 0, end: 4, color: Colors.amber));
  });

  test('picks the repeated sentence nearest to where it was saved', () {
    final runs = colorRuns(['abc xx', 'yy abc'], [passage('abc', at: 0.9)]);
    expect(runs[0], isEmpty);
    expect(runs[1].single.start, 3);
  });

  test('the first passage wins where they overlap; unknown text is left', () {
    final runs = colorRuns(
      ['abcdef'],
      [passage('cd', color: Colors.blue), passage('abcdef'), passage('zzz')],
    );
    expect(
      [for (final r in runs.single) r.color],
      [Colors.amber, Colors.blue, Colors.amber],
    );
  });
}
