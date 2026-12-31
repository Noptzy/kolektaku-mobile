import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/reader/spread_plan.dart';

void main() {
  test('one page at a time gives every page its own sheet and an end', () {
    final spreads = spreadsOf([3], each: 1);
    expect(spreads.map((one) => (one.first, one.count)), [
      (0, 1),
      (1, 1),
      (2, 1),
      (3, 0),
    ]);
    expect(spreads.last.isDivider, isTrue);
  });

  test('two pages share a sheet and an odd one stays alone', () {
    final spreads = spreadsOf([5, 2], each: 2);
    expect(spreads.map((one) => (one.chapter, one.first, one.count)), [
      (0, 0, 2),
      (0, 2, 2),
      (0, 4, 1),
      (0, 5, 0),
      (1, 0, 2),
      (1, 2, 0),
    ]);
  });

  test('a page is found on its own sheet', () {
    final spreads = spreadsOf([5, 4], each: 2);
    expect(spreadAt(spreads, chapter: 0, page: 0), 0);
    expect(spreadAt(spreads, chapter: 0, page: 3), 1);
    expect(spreadAt(spreads, chapter: 1, page: 2), 5);
    expect(spreadAt(const [], chapter: 0, page: 2), 0);
  });

  test('the end of a chapter still counts as its last page', () {
    expect(spreadsOf([5], each: 2).last.last, 4);
  });

  test('the counter names both pages that are open', () {
    expect(spreadCounter(5, 60, each: 1), '6 / 60');
    expect(spreadCounter(4, 60, each: 2), '5–6 / 60');
    expect(spreadCounter(5, 60, each: 2), '5–6 / 60');
    expect(spreadCounter(4, 5, each: 2), '5 / 5');
  });
}
