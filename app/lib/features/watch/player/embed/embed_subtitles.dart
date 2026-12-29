import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../src/rust/dto/cues.dart';
import '../../../../src/rust/dto/stream_extras.dart';
import 'embed_event.dart';

const frameScheme = 'frame';
const _linesPatience = Duration(seconds: 12);

String frameTrackUrl(String label) =>
    '$frameScheme:${Uri.encodeComponent(label)}';

String? frameTrackLabel(String url) {
  const start = '$frameScheme:';
  if (!url.startsWith(start)) return null;
  return Uri.decodeComponent(url.substring(start.length));
}

String trackVariantOf(String label) {
  final name = label.toLowerCase();
  if (name.contains('forced') || name.contains('signs')) return 'forced';
  if (name.contains('sdh') || name.contains('cc')) return 'sdh';
  return 'full';
}

class EmbedSubtitles {
  EmbedSubtitles({required this.ask});

  final void Function(String label) ask;
  final ValueNotifier<List<SubtitleDto>> tracks = ValueNotifier(const []);
  final Map<String, List<CueDto>> _lines = {};
  final Map<String, Completer<List<CueDto>>> _awaited = {};

  void reset() {
    tracks.value = const [];
    _lines.clear();
  }

  void list(List<EmbedTrack> found) {
    final next = [
      for (final track in found)
        SubtitleDto(
          label: track.label,
          language: track.language,
          variant: trackVariantOf(track.label),
          url: frameTrackUrl(track.label),
          isDefault: false,
        ),
    ];
    if (!listEquals(next, tracks.value)) tracks.value = next;
  }

  void hear(EmbedLines? lines) {
    if (lines == null || lines.cues.isEmpty) return;
    _lines[lines.label] = lines.cues;
    _awaited.remove(lines.label)?.complete(lines.cues);
  }

  Future<List<CueDto>> read(String url) {
    final label = frameTrackLabel(url);
    if (label == null) return Future.error(ArgumentError.value(url));
    final known = _lines[label];
    if (known != null) return Future.value(known);
    final waiting = _awaited.putIfAbsent(label, Completer.new);
    ask(label);
    return waiting.future.timeout(_linesPatience);
  }

  void dispose() => tracks.dispose();
}
