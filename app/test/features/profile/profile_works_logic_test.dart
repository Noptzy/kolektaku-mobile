import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/profile/known_logic.dart';
import 'package:kolektaku/features/profile/works_logic.dart';
import 'package:kolektaku/src/rust/dto/profile.dart';

import 'profile_support.dart';

void main() {
  test('every voiced character is its own row', () {
    final items = [
      work(1, voiced: [voicedBy(1, 'Mayoi'), voicedBy(2, 'Nadeko')]),
      work(2, credit: 'Theme Song Performance'),
      work(3, voiced: [voicedBy(3, 'Sora')], credit: 'Director'),
    ];
    expect(voicedRows(items).map((row) => row.voiced!.name), [
      'Mayoi',
      'Nadeko',
      'Sora',
    ]);
    expect(workRows(items).map((row) => row.item.media.titleRomaji), [
      'Judul 2',
      'Judul 3',
    ]);
  });

  test('years run from what is coming to what has no date', () {
    final years = yearsOf(
      workRows([
        work(1, year: null),
        work(2, year: 2019),
        work(3, year: null, status: 'NOT_YET_RELEASED'),
        work(4, year: 2023),
      ]),
    );
    expect(years.map((year) => year.heading), [
      soonHeading,
      '2023',
      '2019',
      unknownYearHeading,
    ]);
  });

  test('a card tells the part first and the format second', () {
    final voiced = workCard(
      voicedRows([
        work(1, voiced: [voicedBy(1, 'A')]),
      ]).single,
    );
    expect((voiced.title, voiced.extra), ('A', 'Judul 1'));
    expect((voiced.lead, voiced.note, voiced.hot), ('Tokoh utama', 'TV', true));
    final side = workCard(
      voicedRows([
        work(1, voiced: [voicedBy(1, 'A', role: 'SUPPORTING')]),
      ]).single,
    );
    expect((side.lead, side.hot), ('Pendukung', false));
    final plain = workCard((item: work(2), voiced: null));
    expect((plain.lead, plain.note, plain.hot), ('TV', null, false));
  });

  test('the best known titles are the highest rated with a picture', () {
    final best = bestOf([
      work(1, score: 9),
      work(2, score: 7, banner: 'b'),
      work(3, score: 8, banner: 'a'),
      work(4, score: 6, banner: 'a'),
    ]);
    expect(best.map((item) => item.media.id.toInt()), [3, 2]);
    expect(bestKnown(best), isEmpty);
    final many = [for (var id = 1; id < 6; id++) work(id, banner: '$id')];
    expect(bestKnown(bestOf(many)), hasLength(mostKnown));
  });

  test('without a story the works sum the profile up', () {
    expect(
      briefOf(ProfileKindDto.studio, [
        work(1, year: 2015),
        work(2, year: 2013),
      ]),
      'Terlibat di 2 judul sejak 2013, dimulai dari Judul 2.',
    );
    expect(
      briefOf(ProfileKindDto.character, [work(1, year: 2015)]),
      'Muncul di Judul 1 (2015).',
    );
    expect(briefOf(ProfileKindDto.staff, [work(1, year: null)]), isNull);
  });
}
