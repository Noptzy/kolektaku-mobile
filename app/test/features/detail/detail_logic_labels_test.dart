import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/dates.dart';
import 'package:kolektaku/core/labels.dart';
import 'package:kolektaku/features/detail/detail_info.dart';
import 'package:kolektaku/features/detail/episode_window.dart';
import 'package:kolektaku/features/detail/face/title_facts.dart';
import 'package:kolektaku/features/detail/info/info_rows.dart';
import 'package:kolektaku/src/rust/dto/credits.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import 'detail_support.dart';

void main() {
  group('labels', () {
    test('formats and statuses are in Indonesian', () {
      expect(formatLabel('MOVIE'), 'Film');
      expect(formatLabel('TV_SHORT'), 'TV');
      expect(formatLabel('ONE_SHOT'), 'One-shot');
      expect(formatLabel(null), isNull);
      expect(statusLabel('FINISHED', MediaKindDto.anime), 'Tamat');
      expect(statusLabel('RELEASING', MediaKindDto.anime), 'Sedang tayang');
      expect(statusLabel('RELEASING', MediaKindDto.manga), 'Berlanjut');
      expect(
        statusLabel('NOT_YET_RELEASED', MediaKindDto.manga),
        'Belum terbit',
      );
    });

    test('relations have Indonesian names and a safe fallback', () {
      expect(relationLabel('SEQUEL'), 'Lanjutan');
      expect(relationLabel('PREQUEL'), 'Sebelumnya');
      expect(relationLabel('SOMETHING_NEW'), 'Terkait');
    });
  });
  group('dates', () {
    test('a full date, a month and a bare year', () {
      expect(
        formatDate(const DateDto(year: 2016, month: 8, day: 26)),
        '26 Agu 2016',
      );
      expect(formatDate(const DateDto(year: 2016, month: 8)), 'Agu 2016');
      expect(formatDate(const DateDto(year: 2016)), '2016');
      expect(formatDate(const DateDto()), isNull);
    });
  });
  group('DetailInfo', () {
    test('a catalog detail joins year, format, status and count', () {
      final info = DetailInfo.fromView(catalogView(), MediaKindDto.anime);
      expect(info.title, 'Kimi no Na wa.');
      expect(info.englishTitle, 'Your Name.');
      expect(info.meta, '2016 · Film · 1j 47m · Tamat');
      expect(info.limited, isFalse);
      expect(info.isFilm, isTrue);
      expect(info.score, 8.6);
    });

    test('the synopsis of a catalog detail is plain text', () {
      final info = DetailInfo.fromView(
        catalogView(
          head: detail(description: 'Satu<br><br><b>Dua</b> &amp; tiga'),
        ),
        MediaKindDto.anime,
      );
      expect(info.synopsis, 'Satu\n\nDua & tiga');
    });

    test('the second title is skipped when it equals the first', () {
      final info = DetailInfo.fromView(
        catalogView(
          head: detail(head: summary(english: 'Kimi no Na wa.')),
        ),
        MediaKindDto.anime,
      );
      expect(
        otherNames(
          title: info.title,
          native: info.nativeTitle,
          english: info.englishTitle,
          withLogo: false,
        ),
        isEmpty,
      );
    });

    test('a site-only detail is marked limited and has no score', () {
      final info = DetailInfo.fromView(siteView(), MediaKindDto.anime);
      expect(info.limited, isTrue);
      expect(info.title, 'Judul Situs');
      expect(info.meta, '2024 · TV · 12 episode');
      expect(info.score, isNull);
      expect(info.isFilm, isFalse);
    });
  });
  group('info rows', () {
    test('empty values are left out', () {
      final rows = mediaInfoRows(detail(), MediaKindDto.anime);
      final said = {for (final row in rows) row.name: row.text};
      expect(said.keys, containsAll(['Tayang', 'Studio', 'Jumlah']));
      expect(said.keys, isNot(contains('Volume')));
      expect(said['Diangkat dari'], 'Cerita asli');
      expect(said.values.every((text) => text.isNotEmpty), isTrue);
    });

    test('the next airing episode is told next to the title', () {
      final info = DetailInfo.fromView(
        catalogView(
          head: detail(
            nextAiring: NextAiringDto(
              episode: 5,
              airingAtSecs: BigInt.from(1800000000),
            ),
          ),
        ),
        MediaKindDto.anime,
      );
      expect(info.nextUp, startsWith('Episode 5 tayang '));
    });
  });
  group('episode windows', () {
    test('a short list has no windows', () {
      expect(windowsFor(50, 50), isEmpty);
    });

    test('a long list is cut in windows of fifty with a short last one', () {
      final windows = windowsFor(120, 50);
      expect(windows.length, 3);
      expect((windows[0].start, windows[0].end), (0, 50));
      expect((windows[2].start, windows[2].end), (100, 120));
    });

    test('labels show the first and last number of the window', () {
      final sorted = sortedUnits(units(120).units, descending: false);
      expect(windowsFor(120, 50)[1].label(sorted), '51-100');
    });

    test('sorting never changes the source list', () {
      final source = units(3).units.reversed.toList();
      expect(sortedUnits(source, descending: false).first.number, 1);
      expect(sortedUnits(source, descending: true).first.number, 3);
      expect(source.first.number, 3);
    });

    test('finding a number gives its window and index', () {
      final sorted = sortedUnits(units(120).units, descending: false);
      expect(windowIndexOf(sorted, 75, 50), 1);
      expect(windowIndexOf(sorted, 999, 50), 0);
      expect(indexOfNumber(sorted, 75), 74);
      expect(indexOfNumber(sorted, 999), isNull);
    });

    test('first and next unit', () {
      final all = units(3).units;
      expect(unitAfter(all, 1)!.number, 2);
      expect(unitAfter(all, 3), isNull);
    });
  });
}
