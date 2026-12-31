import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../src/rust/dto/catalog_keys.dart';
import '../settings/catalog_key_labels.dart';
import '../welcome/welcome_store.dart';

const keyPromptMarker = 'catalog_key_prompt_seen';

final keyPromptStoreProvider = Provider<WelcomeStore>(
  (ref) => const FileWelcomeStore(
    getApplicationSupportDirectory,
    marker: keyPromptMarker,
  ),
);

List<CatalogServiceDto> missingKeys(CatalogKeysDto keys) => [
  for (final service in CatalogServiceDto.values)
    if (!keyIsSet(keys, service)) service,
];
