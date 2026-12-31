import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/collection/history_logic.dart';

import 'collection_support.dart';

void main() {
  test('the search ignores case and also matches the episode', () {
    final items = [progress(1, title: 'Hotaru'), progress(2, unit: 7)];
    expect(filterHistory(items, '  HOTARU ').single.title, 'Hotaru');
    expect(filterHistory(items, 'episode 7').single.title, 'Judul 2');
    expect(filterHistory(items, ''), items);
  });

  test('the same title on another episode has its own key', () {
    expect(
      historyKey(progress(1, unit: 1)),
      isNot(historyKey(progress(1, unit: 2))),
    );
  });
}
