import 'package:flutter/services.dart';

import '../background_checks.dart';
import '../pip.dart';
import '../shared_image.dart';

class NoPip implements PipHost {
  const NoPip();

  @override
  Stream<bool> get modeChanges => const Stream.empty();

  @override
  Stream<void> get toggleRequests => const Stream.empty();

  @override
  Future<void> arm({
    required bool playing,
    int width = 16,
    int height = 9,
  }) async {}

  @override
  Future<void> update({required bool playing}) async {}

  @override
  Future<void> disarm() async {}

  @override
  Future<bool> enterNow() async => false;

  @override
  Future<void> dispose() async {}
}

class NoSharedImages implements SharedImages {
  const NoSharedImages();

  @override
  Future<Uint8List?> take() async => null;
}

class NoScheduler implements ChecksScheduler {
  const NoScheduler();

  @override
  Future<void> schedule(int hours, {required bool cellular}) async {}

  @override
  Future<void> cancel() async {}
}
