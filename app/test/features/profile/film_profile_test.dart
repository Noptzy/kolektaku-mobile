import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/films/film_detail_screen.dart';
import 'package:kolektaku/features/profile/film_profile.dart';
import 'package:kolektaku/features/profile/place_text.dart';
import 'package:kolektaku/features/profile/profile_request.dart';
import 'package:kolektaku/features/profile/profile_screen.dart';
import 'package:kolektaku/src/rust/dto/film_facts.dart';
import 'package:kolektaku/src/rust/dto/film_makers.dart';
import 'package:kolektaku/src/rust/dto/film_profile.dart';
import 'package:kolektaku/src/rust/dto/films.dart';
import 'package:kolektaku/src/rust/dto/profile_facts.dart';
import 'package:kolektaku/widgets/wide_card.dart';

import '../../support/fake_film_gateway.dart';
import '../../support/screen_harness.dart';

FilmWorkDto _work(FilmRefDto film, {String? part, String? job}) => FilmWorkDto(
  card: filmNamed('Better Call Saul', film),
  character: part,
  job: job,
);

FilmProfileDto _maker(List<FilmWorkDto> works) => FilmProfileDto(
  id: BigInt.from(59410),
  name: 'Bob Odenkirk',
  about: 'Aktor Amerika.',
  facts: const [
    ProfileFactDto(kind: FactKindDto.occupations, value: 'Acting'),
    ProfileFactDto(kind: FactKindDto.homeTown, value: 'Berwyn, Illinois, USA'),
  ],
  links: const [],
  works: works,
);

ProfileRequest _request(FilmMakerKindDto maker) => ProfileRequest.filmMaker(
  maker,
  id: BigInt.from(59410),
  name: 'Bob Odenkirk',
);

void main() {
  test('a film and a series with the same number stay apart', () {
    for (final kind in FilmKindDto.values) {
      final film = FilmRefDto(kind: kind, id: 60059);
      expect(filmOfWork(filmWorkId(film)), film);
    }
  });

  test('parts are told in Indonesian and names are left alone', () {
    expect(partName('Sid (voice)'), 'Sid (suara)');
    expect(partName('Self - Host'), 'Diri sendiri - Host');
    expect(partName('Selfridge'), 'Selfridge');
  });

  test('the country of a place is told in Indonesian', () {
    expect(placeText('Tokyo Prefecture, Japan'), 'Tokyo Prefektur, Jepang');
    expect(placeText('Los Gatos, California'), 'Los Gatos, California');
    expect(placeText(''), '');
  });

  testWidgets('a film person shows their work and opens the film', (
    tester,
  ) async {
    final harness = ScreenHarness();
    harness.films.makerResult = _maker([
      _work(breakingBad, part: 'Saul Goodman', job: 'Producer'),
    ]);
    await harness.pump(
      tester,
      ProfileScreen(request: _request(FilmMakerKindDto.person)),
    );
    expect(harness.films.makersAsked, [(FilmMakerKindDto.person, 59410)]);
    expect(find.text('Aktor'), findsOneWidget);
    expect(find.text('Berwyn, Illinois, Amerika Serikat'), findsOneWidget);
    expect(find.text('Karya'), findsOneWidget);
    expect(
      find.textContaining('Saul Goodman, Produser', findRichText: true),
      findsOneWidget,
    );
    await tester.ensureVisible(find.byType(WideCard));
    await tester.tap(find.byType(WideCard));
    await tester.pumpAndSettle();
    final visit = harness.visits.single;
    expect(visit.path, Routes.film);
    expect(visit.extra, breakingBad);
  });

  testWidgets('cast, crew and studios of a film open their page', (
    tester,
  ) async {
    final harness = ScreenHarness();
    harness.films
      ..cast = [
        CastMemberDto(id: BigInt.from(7), name: 'Aktor Uji', character: 'Paul'),
      ]
      ..facts = FilmFactsDto(
        crew: [
          CrewMemberDto(
            id: BigInt.from(8),
            name: 'Kru Uji',
            jobs: const ['Director'],
          ),
        ],
        firms: [
          FilmFirmDto(id: BigInt.from(9), name: 'Studio Uji', isNetwork: false),
        ],
        makers: const [],
        networks: const [],
        studios: const [],
        countries: const [],
      );
    await harness.pump(tester, const FilmDetailScreen(film: dune));
    for (final name in ['Kru Uji', 'Aktor Uji', 'Studio Uji']) {
      for (var step = 0; find.text(name).evaluate().isEmpty; step++) {
        expect(step, lessThan(20));
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text(name).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(name).first);
      await tester.pumpAndSettle();
      final request = harness.visits.last.extra! as ProfileRequest;
      expect(request.name, name);
      expect(request.hasLogo, name == 'Studio Uji');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
    expect(harness.visits.map((one) => one.path).toSet(), {Routes.profile});
  });
}
