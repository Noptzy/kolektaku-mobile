import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/search/search_suggestions.dart';

void main() {
  test('every kind takes its turn and nothing comes twice', () {
    final mixed = takeTurns([
      ['Anime 1', 'Sama', 'Anime 3'],
      ['Film 1'],
      ['Komik 1', 'Sama'],
    ], 5);
    expect(mixed, ['Anime 1', 'Film 1', 'Komik 1', 'Sama', 'Anime 3']);
  });

  test('no more than asked and nothing from empty lists', () {
    expect(
      takeTurns([
        ['a', 'b'],
        const [],
      ], 1),
      ['a'],
    );
    expect(takeTurns(const [], 8), isEmpty);
  });
}
