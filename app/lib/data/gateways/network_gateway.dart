import '../../src/rust/api/network.dart' as api;
import '../../src/rust/dto/network.dart';

abstract interface class NetworkGateway {
  Future<NetworkStateDto> state();

  Future<NetworkStateDto> setOfflineMode(bool on);
}

class BridgeNetworkGateway implements NetworkGateway {
  const BridgeNetworkGateway();

  @override
  Future<NetworkStateDto> state() => api.networkState();

  @override
  Future<NetworkStateDto> setOfflineMode(bool on) =>
      api.setOfflineMode(enabled: on);
}
