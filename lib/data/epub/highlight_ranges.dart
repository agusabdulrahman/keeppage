import 'dart:ui';

/// A saved passage to colour in a chapter. [fraction] (0–1) is roughly where
/// in the chapter it was saved, to choose between repeated sentences.
typedef Passage = ({String quote, double fraction, Color color});

/// A coloured piece of one text: offsets [start] (inclusive) to [end].
typedef ColorRun = ({int start, int end, Color color});

final RegExp _space = RegExp(r'\s');

/// Finds [passages] in the chapter's [texts] and returns the runs to colour
/// in each one. Whitespace is ignored, because a selection across paragraphs
/// joins them without any. Where passages overlap, the first one wins.
List<List<ColorRun>> colorRuns(List<String> texts, List<Passage> passages) {
  final flat = StringBuffer();
  final at = <(int, int)>[]; // flat index → (text, offset)
  for (var t = 0; t < texts.length; t++) {
    for (var i = 0; i < texts[t].length; i++) {
      final char = texts[t][i];
      if (_space.hasMatch(char)) continue;
      flat.write(char);
      at.add((t, i));
    }
  }
  final chapter = flat.toString();
  final colors = [for (final t in texts) List<Color?>.filled(t.length, null)];

  for (final passage in passages.reversed) {
    final quote = passage.quote.replaceAll(_space, '');
    if (quote.isEmpty) continue;
    final wanted = passage.fraction * chapter.length;
    int? best;
    for (
      var i = chapter.indexOf(quote);
      i >= 0;
      i = chapter.indexOf(quote, i + 1)
    ) {
      if (best == null || (i - wanted).abs() < (best - wanted).abs()) best = i;
    }
    if (best == null) continue;
    final end = best + quote.length - 1;
    final (firstText, firstOffset) = at[best];
    final (lastText, lastOffset) = at[end];
    for (var t = firstText; t <= lastText; t++) {
      final from = t == firstText ? firstOffset : 0;
      final to = t == lastText ? lastOffset + 1 : texts[t].length;
      colors[t].fillRange(from, to, passage.color);
    }
  }

  return [for (final chars in colors) _runs(chars)];
}

List<ColorRun> _runs(List<Color?> chars) {
  final runs = <ColorRun>[];
  var start = 0;
  for (var i = 1; i <= chars.length; i++) {
    if (i < chars.length && chars[i] == chars[start]) continue;
    if (chars[start] case final color?) {
      runs.add((start: start, end: i, color: color));
    }
    start = i;
  }
  return runs;
}
