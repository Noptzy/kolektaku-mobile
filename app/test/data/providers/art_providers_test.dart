import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/art_providers.dart';
import 'package:kolektaku/features/films/film_cards.dart';
import 'package:kolektaku/src/rust/dto/art.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../../support/fake_film_gateway.dart';
import '../../support/screen_harness.dart';

const _art = TitleArtDto(
  logo: TitleLogoDto(url: 'https://img.test/logo.png', ratio: 2.5),
  wides: ['https://img.test/wide.jpg'],
  posters: [],
);

MediaRefDto _reference(MediaRefKind kind, {int id = 0, String source = ''}) =>
    MediaRefDto(kind: kind, id: BigInt.from(id), source: source, item: 'x');

void main() {
  test('anime and films ask with their own number', () async {
    final harness = ScreenHarness();
    harness.art.anime[21] = _art;
    harness.art.films[dune] = _art;
    final box = harness.container();
    addTearDown(box.dispose);
    final anime = _reference(MediaRefKind.catalog, id: 21);
    expect(await box.read(titleArtProvider(anime).future), _art);
    final film = filmReference(dune);
    expect(await box.read(titleArtProvider(film).future), _art);
    expect(harness.art.asked, [21, dune]);
  });

  test('a title that only a site knows has no pictures', () async {
    final harness = ScreenHarness();
    final box = harness.container();
    addTearDown(box.dispose);
    final site = _reference(MediaRefKind.source, source: 'situs');
    expect(await box.read(titleArtProvider(site).future), noArt);
    expect(harness.art.asked, isEmpty);
  });
}
