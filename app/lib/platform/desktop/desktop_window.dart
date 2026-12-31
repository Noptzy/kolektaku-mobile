import 'package:flutter/services.dart';

class DesktopWindow {
  const DesktopWindow({this.channel = const MethodChannel(channelName)});

  static const channelName = 'app.kolektaku.mobile/window';

  final MethodChannel channel;

  Future<void> setFullscreen(bool on) =>
      channel.invokeMethod<void>('fullscreen', on);

  Future<bool> isOnline() async =>
      await channel.invokeMethod<bool>('online') ?? true;
}
