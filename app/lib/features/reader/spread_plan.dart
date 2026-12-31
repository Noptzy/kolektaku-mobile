import 'dart:math' as math;

class Spread {
  const Spread(this.chapter, this.first, this.count);

  final int chapter;
  final int first;
  final int count;

  bool get isDivider => count == 0;

  int get last => first + count - 1;
}

List<Spread> spreadsOf(List<int> pages, {required int each}) => [
  for (final (chapter, total) in pages.indexed) ...[
    for (var first = 0; first < total; first += each)
      Spread(chapter, first, math.min(each, total - first)),
    Spread(chapter, total, 0),
  ],
];

int spreadAt(List<Spread> spreads, {required int chapter, required int page}) {
  final at = spreads.indexWhere(
    (one) => one.chapter == chapter && (one.isDivider || page <= one.last),
  );
  return at < 0 ? 0 : at;
}

String spreadCounter(int page, int total, {required int each}) {
  final first = page ~/ each * each;
  final last = math.min(first + each, total);
  final shown = last - first > 1 ? '${first + 1}–$last' : '${first + 1}';
  return '$shown / $total';
}
