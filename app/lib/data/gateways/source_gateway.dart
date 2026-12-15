import '../../src/rust/api/sources.dart' as api;
import '../../src/rust/dto/sources.dart';

abstract interface class SourceGateway {
  Future<List<SourceStatusDto>> status();

  Future<void> setEnabled(String id, bool enabled);

  Future<SourcePingDto> ping(String id);

  Future<String?> logo(String id);
}

class BridgeSourceGateway implements SourceGateway {
  const BridgeSourceGateway();

  @override
  Future<List<SourceStatusDto>> status() => api.sourcesStatus();

  @override
  Future<void> setEnabled(String id, bool enabled) =>
      api.setSourceEnabled(id: id, enabled: enabled);

  @override
  Future<SourcePingDto> ping(String id) => api.pingSource(id: id);

  @override
  Future<String?> logo(String id) => api.sourceLogo(id: id);
}
