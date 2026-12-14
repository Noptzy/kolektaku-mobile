import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/offline/offline_shelf_view.dart';
import 'package:kolektaku/features/offline/offline_titles.dart';
import 'package:kolektaku/src/rust/dto/downloads.dart';
import 'package:kolektaku/src/rust/dto/library.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../downloads/download_support.dart';

DownloadDto saved(int id, int title, double episode, {bool done = true}) =>
    DownloadDto(
      id: id,
      target: target(episode, id: title, title: 'Judul $title'),
      phase: done ? DownloadPhaseDto.done : DownloadPhaseDto.failed,
      progress: 1,
      bytes: BigInt.zero,
      filePath: done ? '/f/$id.mkv' : null,
      interrupted: false,
      skips: const [],
    );

ProgressDto watched(int title, int secs) => ProgressDto(
  reference: catalogRef(title),
  kind: MediaKindDto.anime,
  unitNumber: 1,
  title: 'Judul $title',
  position: 10,
  length: 100,
  updatedAtSecs: BigInt.from(secs),
  completed: false,
);

void main() {
  test('finished downloads are grouped per title with episodes in order', () {
    final shelves = offlineShelves([
      saved(1, 7, 2),
      saved(2, 7, 1),
      saved(3, 8, 1),
      saved(4, 9, 1, done: false),
    ], const []);
    expect(shelves.map((shelf) => shelf.title), ['Judul 8', 'Judul 7']);
    expect(shelves.last.episodes.map((job) => job.target.episode), [1, 2]);
  });

  test('the title watched last comes first', () {
    final shelves = offlineShelves(
      [saved(1, 7, 1), saved(2, 8, 1)],
      [watched(7, 500), watched(8, 100), watched(7, 300)],
    );
    expect(shelves.first.title, 'Judul 7');
    expect(shelves.first.lastWatchedSecs, 500);
  });

  test('episode buttons are short', () {
    expect(episodeChip(3), 'Eps 3');
    expect(episodeChip(6.5), 'Eps 6.5');
  });
}
