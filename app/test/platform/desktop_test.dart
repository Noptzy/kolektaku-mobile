import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/fullscreen_mode.dart';
import 'package:kolektaku/platform/desktop/desktop_connectivity.dart';
import 'package:kolektaku/platform/desktop/desktop_downloads.dart';
import 'package:kolektaku/platform/desktop/desktop_media.dart';
import 'package:kolektaku/platform/desktop/desktop_installer.dart';
import 'package:kolektaku/platform/desktop/desktop_quiet.dart';
import 'package:kolektaku/platform/desktop/desktop_window.dart';
import 'package:kolektaku/platform/device_kind.dart';
import 'package:kolektaku/platform/pip.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(DesktopWindow.channelName);
  final calls = <(String, Object?)>[];
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add((call.method, call.arguments));
      return call.method == 'online' ? false : null;
    });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('windows gets the desktop parts, android keeps its own', () {
    expect(devicePip(), isA<ChannelPipHost>());
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(deviceConnectivity(), isA<DesktopConnectivity>());
    expect(deviceDownloads(), isA<DesktopDownloads>());
    expect(deviceMedia(), isA<DesktopMedia>());
    expect(devicePip(), isA<NoPip>());
    expect(deviceSharedImages(), isA<NoSharedImages>());
    expect(deviceInstaller(), isA<DesktopInstaller>());
    expect(deviceScheduler(), isA<NoScheduler>());
  });

  test('each device names the folder that really holds the downloads', () {
    expect(savedFolder, 'Movies/Kolektaku');
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(savedFolder, 'Downloads/Kolektaku');
  });

  test('parts that windows lacks stay quiet', () async {
    const pip = NoPip();
    await pip.arm(playing: true);
    await pip.update(playing: false);
    await pip.disarm();
    expect(await pip.enterNow(), isFalse);
    expect(await pip.modeChanges.isEmpty, isTrue);
    expect(await pip.toggleRequests.isEmpty, isTrue);
    await pip.dispose();
    expect(await const NoSharedImages().take(), isNull);
    expect(await const DesktopInstaller().abis(), [windowsBuild]);
    await const NoScheduler().schedule(3, cellular: false);
    await const NoScheduler().cancel();
  });

  test('a computer plays every codec and is not metered', () async {
    final can = await const DesktopMedia().decoders();
    expect([can.h264, can.hevc, can.hevcTenBit, can.av1], everyElement(isTrue));
    expect(await const DesktopMedia().metered(), isFalse);
  });

  test('fullscreen moves the window on windows', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await const DeviceFullscreenMode().enter();
    await const DeviceFullscreenMode().exit();
    expect(calls, [('fullscreen', true), ('fullscreen', false)]);
  });

  test('the window tells whether the internet is there', () async {
    expect(await const DesktopWindow().isOnline(), isFalse);
  });

  test('downloads live in a Kolektaku folder', () async {
    final home = await Directory.systemTemp.createTemp('unduhan');
    addTearDown(() => home.delete(recursive: true));
    final device = DesktopDownloads(home: () async => home);
    final folder = await device.folder();
    expect(folder, contains('Kolektaku'));
    final file = File.fromUri(home.uri.resolve('satu.mp4'));
    await file.writeAsString('isi');
    expect(await device.exists(file.path), isTrue);
    expect(await device.publish(file.path), isNull);
    expect(await device.openForReading(file.path), isNull);
    expect(await device.delete(file.path), isTrue);
    expect(await device.delete(file.path), isFalse);
    expect(await device.exists(file.path), isFalse);
  });
}
