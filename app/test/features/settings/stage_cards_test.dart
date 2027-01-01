import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/gateway_providers.dart';
import 'package:kolektaku/features/settings/stage/preview_covers.dart';
import 'package:kolektaku/src/rust/dto/cards.dart';
import 'package:kolektaku/src/rust/dto/home.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';

import '../../support/fake_catalog_gateway.dart';

MediaCardDto card(int id, String title, String? cover) => MediaCardDto(
  reference: MediaRefDto(
    kind: MediaRefKind.catalog,
    id: BigInt.from(id),
    source: '',
    item: '',
  ),
  title: title,
  coverUrl: cover,
  genres: const [],
  sources: const [],
  limited: false,
);

void main() {
  test('a sample keeps the title and the cover of the same card', () async {
    final catalog = FakeCatalogGateway();
    catalog.storedParts[(
      MediaKindDto.anime,
      HomePartDto.top,
    )] = HomePartOutcomeDto(
      sections: [
        HomeSectionDto(
          id: 'top',
          cards: [
            card(1, 'Tanpa sampul', null),
            card(2, 'Berserk', 'berserk.jpg'),
            card(3, 'Berserk lagi', 'berserk.jpg'),
          ],
        ),
      ],
      notices: const [],
      fetchedAtSecs: BigInt.zero,
      fresh: true,
    );
    final container = ProviderContainer(
      overrides: [catalogGatewayProvider.overrideWithValue(catalog)],
    );
    addTearDown(container.dispose);
    final cards = await container.read(
      previewCardsProvider(HomeFocusDto.anime).future,
    );
    expect(cards, [(title: 'Berserk', cover: 'berserk.jpg')]);
  });
}
