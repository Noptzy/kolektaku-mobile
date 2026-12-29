import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/gateway_providers.dart';
import '../../src/rust/dto/catalog_keys.dart';
import 'catalog_key_card.dart';
import 'catalog_key_labels.dart';
import 'tmdb_credit.dart';

final catalogKeysProvider = FutureProvider<CatalogKeysDto>(
  (ref) => ref.watch(catalogKeyGatewayProvider).current(),
);

class CatalogKeySection extends ConsumerWidget {
  const CatalogKeySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keys = ref.watch(catalogKeysProvider).value;
    if (keys == null) return const SizedBox(height: 120);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final service in CatalogServiceDto.values)
          CatalogKeyCard(
            key: Key('catalog-key-${service.name}'),
            service: service,
            active: keyIsSet(keys, service),
            onChanged: () => ref.invalidate(catalogKeysProvider),
          ),
        const TmdbCredit(),
      ],
    );
  }
}
