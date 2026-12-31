import 'dart:io';

import 'package:video_player/video_player.dart';

import 'playback_engine.dart';

VideoPlayerController controllerFor(PlayableSource source) {
  final url = source.url;
  if (url.startsWith('content://')) {
    return VideoPlayerController.contentUri(Uri.parse(url));
  }
  if (url.startsWith('file://')) {
    return VideoPlayerController.file(File.fromUri(Uri.parse(url)));
  }
  if (url.startsWith('/')) return VideoPlayerController.file(File(url));
  return VideoPlayerController.networkUrl(
    Uri.parse(url),
    httpHeaders: source.headers,
  );
}
