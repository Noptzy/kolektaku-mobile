import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/cover_hue.dart';
import '../../core/theme/logo_light.dart';

typedef CoverPixels = Future<Uint8List?> Function(String url);

const _side = 48;
const _patience = Duration(seconds: 20);

final coverPixelsProvider = Provider<CoverPixels>((ref) => readCoverPixels);

final titleHueProvider = FutureProvider.family<double?, String>((
  ref,
  url,
) async {
  if (url.isEmpty) return null;
  try {
    final pixels = await ref.watch(coverPixelsProvider)(url);
    return pixels == null ? null : hueOfPixels(pixels);
  } on Object {
    return null;
  }
}, retry: (count, error) => null);

final logoTooDarkProvider = FutureProvider.family<bool, String>((
  ref,
  url,
) async {
  try {
    final pixels = await ref.watch(coverPixelsProvider)(url);
    return pixels != null && logoIsTooDark(pixels);
  } on Object {
    return false;
  }
}, retry: (count, error) => null);

Future<Uint8List?> readCoverPixels(String url) async {
  final image = await _load(
    ResizeImage(CachedNetworkImageProvider(url), width: _side, height: _side),
  );
  try {
    final data = await image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    return data?.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

Future<ui.Image> _load(ImageProvider provider) {
  final done = Completer<ui.Image>();
  final stream = provider.resolve(ImageConfiguration.empty);
  late final ImageStreamListener ear;
  ear = ImageStreamListener(
    (info, _) {
      if (!done.isCompleted) done.complete(info.image.clone());
      info.dispose();
      stream.removeListener(ear);
    },
    onError: (error, trace) {
      if (!done.isCompleted) done.completeError(error, trace);
      stream.removeListener(ear);
    },
  );
  stream.addListener(ear);
  return done.future.timeout(_patience);
}
