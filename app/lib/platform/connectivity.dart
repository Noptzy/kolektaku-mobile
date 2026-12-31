import 'package:flutter/services.dart';

import 'steady_signal.dart';

abstract interface class Connectivity {
  Stream<bool> watch();
}

class ChannelConnectivity implements Connectivity {
  const ChannelConnectivity({this.channel = const EventChannel(channelName)});

  static const channelName = 'app.kolektaku.mobile/connectivity';

  final EventChannel channel;

  @override
  Stream<bool> watch() => steadySignal(
    channel
        .receiveBroadcastStream()
        .map((event) => event == true)
        .handleError((Object _) {}),
  );
}
