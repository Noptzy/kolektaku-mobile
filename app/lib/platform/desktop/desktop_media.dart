import '../../src/rust/dto/torrent.dart';
import '../device_media.dart';

class DesktopMedia implements DeviceMedia {
  const DesktopMedia();

  @override
  Future<DecodersDto> decoders() async =>
      const DecodersDto(h264: true, hevc: true, hevcTenBit: true, av1: true);

  @override
  Future<bool> metered() async => false;
}
