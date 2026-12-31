import 'dart:convert';
import 'dart:io';

import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/profile/profile_request.dart';
import 'package:kolektaku/src/rust/dto/credits.dart';
import 'package:kolektaku/src/rust/dto/profile.dart';
import 'package:kolektaku/src/rust/dto/profile_facts.dart';

import 'design_sample.dart';
import 'sample_detail.dart';
import 'screen_harness.dart';

const _kinds = {
  'orang': ProfileKindDto.staff,
  'karakter': ProfileKindDto.character,
  'studio': ProfileKindDto.studio,
};

const _facts = {
  'orang': {
    FactKindDto.occupations: 'Voice Actor',
    FactKindDto.birthday: '1985-09-03',
    FactKindDto.age: '41',
    FactKindDto.homeTown: 'Sakado, Saitama Prefektur, Jepang',
    FactKindDto.yearsActive: '2004-',
    FactKindDto.favourites: '14500',
  },
  'karakter': {
    FactKindDto.age: '15',
    FactKindDto.gender: 'Male',
    FactKindDto.birthday: '--03-30',
    FactKindDto.nicknames: 'Eren Jaeger, Eren Jäger',
    FactKindDto.favourites: '29600',
  },
  'studio': {
    FactKindDto.studioType: 'animation',
    FactKindDto.favourites: '12500',
  },
};

String? _role(Object? words) => switch (words) {
  'Tokoh utama' || true => 'MAIN',
  'Pendukung' || false => 'SUPPORTING',
  _ => null,
};

AppearanceDto _work(Json row, {VoicedCharacterDto? voiced}) {
  final item = row['item'] as Json;
  return AppearanceDto(
    media: sampleSummary(item),
    role: voiced?.role ?? _role(row['as']),
    characters: [if (voiced != null) voiced.name],
    voiced: [?voiced],
    bannerUrl: item['banner'] as String?,
    coverHdUrl: item['coverHd'] as String?,
    synopsis: item['synopsis'] as String?,
    credit: _role(row['as']) == null ? row['as'] as String? : null,
  );
}

SamplePage sampleProfile(String name) {
  final file = File('$sampleFolder/profil.json');
  final one = (jsonDecode(file.readAsStringSync()) as Json)[name] as Json;
  final voice = one['voice'] as Json?;
  final id = sampleId(one['id']);
  final harness = ScreenHarness();
  harness.catalog.profileResult = ProfileDto(
    id: id,
    name: one['name'] as String,
    nativeName: one['native'] as String?,
    imageUrl: one['image'] as String?,
    description: one['about'] as String? ?? '',
    facts: [
      for (final MapEntry(:key, :value) in _facts[name]!.entries)
        ProfileFactDto(kind: key, value: value),
    ],
    links: const [],
    appearances: [
      for (final row in (one['roles'] as List).cast<Json>())
        _work(
          row,
          voiced: VoicedCharacterDto(
            id: sampleId(row['id']),
            name: row['name'] as String,
            imageUrl: row['image'] as String?,
            role: _role(row['main']),
          ),
        ),
      for (final row in (one['works'] as List).cast<Json>()) _work(row),
    ],
    voice: voice == null
        ? null
        : VoiceActorDto(
            id: sampleId(voice['id']),
            name: voice['name'] as String,
            imageUrl: voice['image'] as String?,
            language: 'Japanese',
          ),
  );
  return (
    harness: harness,
    place: (
      path: Routes.profile,
      extra: ProfileRequest(
        kind: _kinds[name]!,
        id: id,
        name: one['name'] as String,
      ),
    ),
  );
}
