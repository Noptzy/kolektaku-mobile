import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/films/film_turns.dart';

void main() {
  late DateTime at;
  late FilmTurns turns;

  setUp(() {
    at = DateTime(2027);
    turns = FilmTurns(now: () => at);
  });

  void wait(Duration time) => at = at.add(time);

  test('a player that never starts makes room for the next one', () {
    expect(turns.next(again: false), 0);
    wait(const Duration(seconds: 20));
    expect(turns.next(again: true), 1);
    wait(const Duration(seconds: 20));
    expect(turns.next(again: true), 2);
  });

  test('a film that was already playing keeps its player first', () {
    turns.next(again: false);
    wait(const Duration(minutes: 40));
    expect(turns.next(again: true), 0);
    wait(const Duration(seconds: 20));
    expect(turns.next(again: true), 1);
  });

  test('the best player gets another chance after a while', () {
    turns.next(again: false);
    wait(const Duration(seconds: 20));
    turns.next(again: true);
    wait(const Duration(minutes: 5));
    expect(turns.next(again: false), 1);
    wait(const Duration(minutes: 6));
    expect(turns.next(again: false), 0);
  });
}
