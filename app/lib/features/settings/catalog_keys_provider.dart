import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/art_providers.dart';
import '../../data/providers/gateway_providers.dart';
import '../../src/rust/dto/catalog_keys.dart';
import '../films/film_home.dart';

final catalogKeysProvider = FutureProvider<CatalogKeysDto>(
  (ref) => ref.watch(catalogKeyGatewayProvider).current(),
);

void refreshCatalogKeys(WidgetRef ref) {
  ref.invalidate(catalogKeysProvider);
  ref.invalidate(filmHomeProvider);
  ref.invalidate(titleArtProvider);
}
