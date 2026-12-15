import 'package:kolektaku/data/gateways/network_gateway.dart';
import 'package:kolektaku/platform/connectivity.dart';
import 'package:kolektaku/src/rust/dto/network.dart';

class FakeNetworkGateway implements NetworkGateway {
  bool offlineMode = false;
  bool looksDown = false;
  final List<bool> switched = [];

  NetworkStateDto get _now =>
      NetworkStateDto(offlineMode: offlineMode, looksDown: looksDown);

  @override
  Future<NetworkStateDto> state() async => _now;

  @override
  Future<NetworkStateDto> setOfflineMode(bool on) async {
    switched.add(on);
    offlineMode = on;
    return _now;
  }
}

class FakeConnectivity implements Connectivity {
  FakeConnectivity(this.events);

  final Stream<bool> events;

  @override
  Stream<bool> watch() => events;
}
