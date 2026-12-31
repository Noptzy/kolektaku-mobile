import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/gateway_providers.dart';
import 'package:kolektaku/data/providers/home_providers.dart';
import 'package:kolektaku/src/rust/dto/cards.dart';
import 'package:kolektaku/src/rust/dto/home.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../../support/fake_catalog_gateway.dart';

void main() {
  late FakeCatalogGateway gateway;
  late ProviderContainer container;

  setUp(() {
    gateway = FakeCatalogGateway();
    container = ProviderContainer(
      overrides: [catalogGatewayProvider.overrideWithValue(gateway)],
    );
    addTearDown(container.dispose);
  });

  test(
    'the slow new episodes are read from storage, never asked for',
    () async {
      gateway.storedParts[(
        MediaKindDto.anime,
        HomePartDto.latest,
      )] = HomePartOutcomeDto(
        sections: const [HomeSectionDto(id: 'latest', cards: [])],
        notices: const [],
        fetchedAtSecs: BigInt.zero,
        fresh: false,
      );
      final home = await container.read(
        homeProvider(MediaKindDto.anime).future,
      );
      expect(gateway.partAsks.map((ask) => ask.$2), [
        HomePartDto.top,
        HomePartDto.rest,
      ]);
      expect(home.sections.map((section) => section.id), contains('latest'));
    },
  );

  test('stored parts are shown without waiting for the network', () async {
    for (final part in HomePartDto.values) {
      gateway.storedParts[(MediaKindDto.anime, part)] = HomePartOutcomeDto(
        sections: [HomeSectionDto(id: part.name, cards: const [])],
        notices: const [],
        fetchedAtSecs: BigInt.zero,
        fresh: false,
      );
    }
    final home = await container.read(homeProvider(MediaKindDto.anime).future);
    expect(gateway.partAsks, isEmpty);
    expect(home.sections.map((section) => section.id), [
      for (final part in [
        HomePartDto.top,
        HomePartDto.rest,
        HomePartDto.latest,
      ])
        part.name,
    ]);
  });

  test('nothing stored still answers with the catalog parts', () async {
    final home = await container.read(homeProvider(MediaKindDto.manga).future);
    expect(home.sections.where((section) => section.id == 'latest'), isEmpty);
  });
}
