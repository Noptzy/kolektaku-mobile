import '../../src/rust/api/catalog_keys.dart' as api;
import '../../src/rust/dto/catalog_keys.dart';

abstract interface class CatalogKeyGateway {
  Future<CatalogKeysDto> current();

  Future<KeyVerdictDto> save(CatalogServiceDto service, String key);

  Future<void> remove(CatalogServiceDto service);
}

class BridgeCatalogKeyGateway implements CatalogKeyGateway {
  const BridgeCatalogKeyGateway();

  @override
  Future<CatalogKeysDto> current() => api.catalogKeys();

  @override
  Future<KeyVerdictDto> save(CatalogServiceDto service, String key) =>
      api.saveCatalogKey(service: service, key: key);

  @override
  Future<void> remove(CatalogServiceDto service) =>
      api.removeCatalogKey(service: service);
}
