import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/platform/desktop/desktop_downloads.dart';
import 'package:kolektaku/platform/picture_saver.dart';

const _small = 'https://image.tmdb.org/t/p/w780/poster.jpg';
const _whole = 'https://image.tmdb.org/t/p/original/poster.jpg';

void main() {
  test('the file is named after the title and keeps its kind', () {
    expect(
      pictureFileName('https://a.test/x.webp?size=2', 'Re:Zero - Poster 1'),
      'Re Zero - Poster 1.webp',
    );
    expect(pictureFileName('https://a.test/x', '///'), 'Gambar.jpg');
    expect(pictureFileName(_small, 'a' * 200).length, lessThan(100));
  });

  test('the original size is fetched first', () async {
    final asked = <String>[];
    final kept = <String>[];
    final saver = DevicePictureSaver(
      fetch: (url) async {
        asked.add(url);
        return File('x');
      },
      keep: (picture, name) async {
        kept.add(name);
        return true;
      },
    );
    expect(await saver.save(_small, name: 'Dune - Poster 1'), isTrue);
    expect(asked, [_whole]);
    expect(kept, ['Dune - Poster 1.jpg']);
  });

  test('the shown size is the fallback, and failing twice is told', () async {
    final asked = <String>[];
    DevicePictureSaver saver({required bool small}) => DevicePictureSaver(
      fetch: (url) async {
        asked.add(url);
        if (url == _small && small) return File('x');
        throw const SocketException('offline');
      },
      keep: (picture, name) async => true,
    );
    expect(await saver(small: true).save(_small, name: 'a'), isTrue);
    expect(asked, [_whole, _small]);
    expect(await saver(small: false).save(_small, name: 'a'), isFalse);
  });

  test('a second picture never replaces the first on the computer', () async {
    final home = await Directory.systemTemp.createTemp('kolektaku_gambar');
    addTearDown(() => home.delete(recursive: true));
    final source = File.fromUri(home.uri.resolve('asal.jpg'));
    final downloads = DesktopDownloads(home: () async => home);
    for (final words in ['satu', 'dua']) {
      await source.writeAsString(words);
      final kept = await keepInDownloads(
        source,
        'Dune.jpg',
        downloads: downloads,
      );
      expect(kept, isTrue);
    }
    String read(String name) =>
        File.fromUri(home.uri.resolve('Kolektaku/$name')).readAsStringSync();
    expect(read('Dune.jpg'), 'satu');
    expect(read('Dune (2).jpg'), 'dua');
  });
}
