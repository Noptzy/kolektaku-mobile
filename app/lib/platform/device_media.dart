import 'package:flutter/services.dart';

import '../src/rust/dto/torrent.dart';

const commonDecoders = DecodersDto(
  h264: true,
  hevc: true,
  hevcTenBit: false,
  av1: false,
);

abstract interface class DeviceMedia {
  Future<DecodersDto> decoders();

  Future<bool> metered();
}

DecodersDto decodersFrom(Object? answer) {
  if (answer is! Map) return commonDecoders;
  bool flag(String name, bool fallback) =>
      answer[name] is bool ? answer[name] as bool : fallback;
  return DecodersDto(
    h264: flag('h264', true),
    hevc: flag('hevc', true),
    hevcTenBit: flag('hevcTenBit', false),
    av1: flag('av1', false),
  );
}

class ChannelDeviceMedia implements DeviceMedia {
  const ChannelDeviceMedia({this.channel = const MethodChannel(channelName)});

  static const channelName = 'app.kolektaku.mobile/device';

  final MethodChannel channel;

  @override
  Future<DecodersDto> decoders() async {
    try {
      return decodersFrom(await channel.invokeMethod<Object?>('decoders'));
    } on Object {
      return commonDecoders;
    }
  }

  @override
  Future<bool> metered() async {
    try {
      return await channel.invokeMethod<bool>('metered') ?? true;
    } on Object {
      return true;
    }
  }
}
