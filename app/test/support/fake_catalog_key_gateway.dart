import 'package:kolektaku/data/gateways/catalog_key_gateway.dart';
import 'package:kolektaku/src/rust/dto/catalog_keys.dart';

class FakeCatalogKeyGateway implements CatalogKeyGateway {
  KeyVerdictDto verdict = KeyVerdictDto.accepted;
  final Map<CatalogServiceDto, String> saved = {};

  @override
  Future<CatalogKeysDto> current() async => CatalogKeysDto(
    tmdb: saved.containsKey(CatalogServiceDto.tmdb),
    mal: saved.containsKey(CatalogServiceDto.mal),
  );

  @override
  Future<KeyVerdictDto> save(CatalogServiceDto service, String key) async {
    if (verdict != KeyVerdictDto.rejected) saved[service] = key;
    return verdict;
  }

  @override
  Future<void> remove(CatalogServiceDto service) async {
    saved.remove(service);
  }
}
