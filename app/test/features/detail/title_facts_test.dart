import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/dates.dart';
import 'package:kolektaku/core/job_names.dart';
import 'package:kolektaku/core/number_text.dart';
import 'package:kolektaku/features/detail/face/title_facts.dart';
import 'package:kolektaku/features/detail/folk/folk_lists.dart';
import 'package:kolektaku/features/detail/info/info_panel.dart';
import 'package:kolektaku/features/detail/info/info_rows.dart';
import 'package:kolektaku/src/rust/dto/credits.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/standing.dart';

StaffDto _staff(int id, String name, String role) =>
    StaffDto(id: BigInt.from(id), name: name, role: role);

CharacterDto _character(List<VoiceActorDto> actors) => CharacterDto(
  id: BigInt.one,
  name: 'Mitsuha',
  role: 'MAIN',
  voiceActors: actors,
);

void main() {
  test('a standing names its board and its time', () {
    String? line(StandingBoardDto board, {int? year, String? season}) =>
        standingLine(
          StandingDto(place: 3, board: board, year: year, season: season),
        );
    expect(
      line(StandingBoardDto.popular),
      'Nomor 3 paling populer sepanjang masa',
    );
    expect(
      line(StandingBoardDto.rated, year: 2020),
      'Nomor 3 skor tertinggi tahun 2020',
    );
    expect(
      line(StandingBoardDto.popular, year: 2020, season: 'FALL'),
      'Nomor 3 paling populer musim gugur 2020',
    );
    expect(standingLine(null), isNull);
  });

  test('only books name an author, at most two and never twice', () {
    final staff = [
      _staff(1, 'A', 'Story & Art'),
      _staff(1, 'A', 'Original Creator'),
      _staff(2, 'B', 'Editor'),
      _staff(3, 'C', 'Story'),
      _staff(4, 'D', 'Author'),
    ];
    expect(authorOf(staff, MediaKindDto.manga), 'A, C');
    expect(authorOf(staff, MediaKindDto.anime), isNull);
  });

  test('the artist of a book stands next to the writer', () {
    final novel = [
      _staff(1, 'NISIOISIN', 'Story'),
      _staff(2, 'Take', 'Illustration'),
    ];
    expect(authorOf(novel, MediaKindDto.novel), 'NISIOISIN, Take');
    final comic = [
      _staff(1, 'A', 'Story'),
      _staff(2, 'B', 'Art assistance (vols 1-3)'),
      _staff(3, 'C', 'Art'),
    ];
    expect(authorOf(comic, MediaKindDto.manga), 'A, C');
  });

  test('other names never repeat the title', () {
    String names({String? native, String? english, bool logo = false}) =>
        otherNames(
          title: 'Judul',
          native: native,
          english: english,
          withLogo: logo,
        );
    expect(names(native: '題', english: 'JUDUL'), '題');
    expect(names(native: '題', logo: true), 'Judul · 題');
    expect(names(), isEmpty);
  });

  test('numbers are shortened the Indonesian way', () {
    expect(shortNumber(950), '950');
    expect(shortNumber(77800), '77,8 rb');
    expect(shortNumber(1100000), '1,1 jt');
    expect(roundNumber(190000000), '190 jt');
    expect(roundNumber(2799000000), '2,8 M');
    expect(groupedNumber(1234567), '1.234.567');
  });

  test('lengths and spans read short', () {
    expect(briefLength(24), '24 mnt');
    expect(briefLength(167), '2j 47m');
    expect(
      formatSpan(
        const DateDto(year: 2013, month: 4, day: 7),
        const DateDto(year: 2013, month: 9, day: 28),
      ),
      '7 Apr – 28 Sep 2013',
    );
  });

  test('jobs are told in Indonesian and joined once', () {
    expect(jobLabel('Director'), 'Sutradara');
    expect(jobsLabel(['Director', 'Director']), 'Sutradara');
  });

  test('a person with many jobs is one tile', () {
    final folk = staffFolk([
      _staff(1, 'A', 'Director'),
      _staff(1, 'A', 'Producer'),
      _staff(2, 'B', 'Director'),
    ], (_) {});
    expect(folk.map((one) => one.name), ['A', 'B']);
    expect(folk.first.note, contains('Sutradara'));
    expect(folk.first.initial, 'A');
  });

  test('a voice actor belongs to anime only', () {
    final actor = VoiceActorDto(
      id: BigInt.two,
      name: 'Mone',
      language: 'Japanese',
    );
    List entries(MediaKindDto kind, List<VoiceActorDto> actors) =>
        characterEntries([_character(actors)], kind, (_) {});
    expect(entries(MediaKindDto.anime, [actor]).single.voice.name, 'Mone');
    expect(entries(MediaKindDto.anime, const []).single.voice, isNull);
    expect(entries(MediaKindDto.manga, [actor]).single.voice, isNull);
  });

  test('a panel needs three facts or a maker', () {
    final row = infoRow(InfoField.aired, 'Tayang', '2020')!;
    final makers = staffFolk([_staff(1, 'A', 'Director')], (_) {});
    expect(InfoPanel.worthShowing([row, row], const []), isFalse);
    expect(InfoPanel.worthShowing([row, row, row], const []), isTrue);
    expect(InfoPanel.worthShowing(const [], makers), isTrue);
    expect(infoRow(InfoField.aired, 'Tayang', ''), isNull);
    expect(infoRow(InfoField.volumes, 'Volume', 0), isNull);
  });
}
