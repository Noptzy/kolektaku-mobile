import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/dates.dart';
import 'package:kolektaku/features/schedule/schedule_logic.dart';
import 'package:kolektaku/features/schedule/schedule_notifier.dart';

import 'schedule_support.dart';

void main() {
  group('days', () {
    test('a minute around midnight decides the day', () {
      final days = scheduleDays([
        anime(1, DateTime(2026, 12, 30, 23, 59)),
        anime(2, DateTime(2026, 12, 31)),
      ], past: false);
      expect(days.map((day) => day.start), [
        DateTime(2026, 12, 30),
        DateTime(2026, 12, 31),
      ]);
    });

    test('names cross the end of the year without losing count', () {
      final now = DateTime(2026, 12, 31, 23, 50);
      expect(dayName(DateTime(2026, 12, 30), now), 'Kemarin');
      expect(dayName(DateTime(2026, 12, 31), now), 'Hari ini');
      expect(dayName(DateTime(2027), now), 'Besok');
      expect(dayName(DateTime(2027, 1, 2), now), 'Sabtu');
      expect(dayAndMonth(DateTime(2027)), '1 Januari');
    });

    test(
      'timed titles come first by the clock, the others keep their order',
      () {
        final day = DateTime(2026, 12, 30);
        final days = scheduleDays([
          series(9, day),
          anime(2, DateTime(2026, 12, 30, 22)),
          movie(7, day),
          anime(1, DateTime(2026, 12, 30, 19, 30)),
        ], past: false);
        expect(days.single.titles.map((one) => one.title), [
          'Anime 1',
          'Anime 2',
          'Series 9',
          'Film 7',
        ]);
      },
    );

    test('the past runs backwards and no titles means no days', () {
      final days = scheduleDays([
        anime(1, DateTime(2026, 12, 28, 9)),
        anime(2, DateTime(2026, 12, 29, 9)),
      ], past: true);
      expect(days.first.start, DateTime(2026, 12, 29));
      expect(scheduleDays(const [], past: false), isEmpty);
    });

    test('a date without a clock is the same day in every time zone', () {
      expect(dayOfTitle(series(1, DateTime(2027))), DateTime(2027));
    });
  });

  group('words', () {
    test('an episode tells its hour, then that it has aired', () {
      final later = airingWords(
        anime(1, DateTime(2026, 12, 30, 22)),
        wednesday,
      );
      expect(later, (lead: '22.00', note: 'Episode 13', hot: false));
      final earlier = airingWords(
        anime(1, DateTime(2026, 12, 30, 9, 5)),
        wednesday,
      );
      expect(earlier, (lead: 'Sudah tayang', note: 'Episode 13', hot: true));
    });

    test('a series has no invented hour, only its kind and its numbers', () {
      final today = DateTime(2026, 12, 30);
      expect(airingWords(series(1, today), wednesday), (
        lead: 'Series',
        note: 'S2 E5',
        hot: false,
      ));
      expect(unitOfTitle(series(1, today, episode: 1, last: 3)), 'S2 E1–3');
    });

    test('without a number the kind is said once', () {
      final today = DateTime(2026, 12, 30);
      expect(airingWords(movie(1, today), wednesday), (
        lead: 'Film',
        note: null,
        hot: false,
      ));
      final yesterday = DateTime(2026, 12, 29);
      expect(airingWords(movie(1, yesterday), wednesday), (
        lead: 'Sudah rilis',
        note: 'Film',
        hot: true,
      ));
    });

    test('the zone reads like the device', () {
      expect(zoneText(const Duration(hours: 7)), 'GMT+7');
      expect(zoneText(const Duration(hours: 5, minutes: 30)), 'GMT+5:30');
      expect(zoneText(const Duration(hours: -3)), 'GMT-3');
      expect(zoneText(Duration.zero), 'GMT');
    });
  });

  group('view', () {
    final titles = [
      anime(1, DateTime(2026, 12, 30, 22)),
      anime(2, DateTime(2026, 12, 29, 22)),
      series(3, DateTime(2026, 12, 31)),
    ];
    ScheduleView view(ScheduleChoice choice, [Set<Object> own = const {}]) =>
        scheduleView(titles, choice: choice, own: own, now: wednesday);

    test('counts follow the toggles and unknown kinds stay away', () {
      final all = view((kind: ScheduleKind.all, mine: false, past: false));
      expect(all.counts, {
        ScheduleKind.all: 2,
        ScheduleKind.anime: 1,
        ScheduleKind.series: 1,
      });
      final past = view((kind: ScheduleKind.series, mine: false, past: true));
      expect(past.counts[ScheduleKind.series], 0);
      expect(past.shown, isEmpty);
    });

    test('mine keeps only what was saved or opened', () {
      final mine = view(
        (kind: ScheduleKind.all, mine: true, past: false),
        {titles.last.film!},
      );
      expect(mine.shown.single.title, 'Series 3');
    });

    test('a chosen kind that is gone falls back to everything', () {
      final gone = view((kind: ScheduleKind.film, mine: false, past: false));
      expect(gone.shown, hasLength(2));
    });
  });
}
