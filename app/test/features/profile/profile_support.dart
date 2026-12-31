import 'package:kolektaku/src/rust/dto/profile.dart';

import '../detail/detail_support.dart';

VoicedCharacterDto voicedBy(int id, String name, {String role = 'MAIN'}) =>
    VoicedCharacterDto(id: BigInt.from(id), name: name, role: role);

AppearanceDto work(
  int id, {
  int? year = 2020,
  double score = 7,
  String? role,
  String? credit,
  String? banner,
  String status = 'FINISHED',
  List<VoicedCharacterDto> voiced = const [],
}) => AppearanceDto(
  media: summary(
    id: id,
    year: year,
    title: 'Judul $id',
    format: 'TV',
    score: score,
    status: status,
  ),
  role: role,
  credit: credit,
  bannerUrl: banner,
  voiced: voiced,
  characters: [for (final one in voiced) one.name],
);
