import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/platform/device_media.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the phone decoders are read and missing values fall back safely', () {
    final read = decodersFrom({
      'h264': true,
      'hevc': false,
      'hevcTenBit': true,
      'av1': true,
    });
    expect(
      (read.h264, read.hevc, read.hevcTenBit, read.av1),
      (true, false, true, true),
    );
    expect(decodersFrom(null), commonDecoders);
    expect(decodersFrom({'av1': 'yes'}).av1, isFalse);
  });

  test(
    'without the plugin the common decoders and a metered network are assumed',
    () async {
      const device = ChannelDeviceMedia(
        channel: MethodChannel('missing/device'),
      );
      expect(await device.decoders(), commonDecoders);
      expect(await device.metered(), isTrue);
    },
  );
}
