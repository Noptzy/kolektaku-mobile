import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../src/rust/dto/cues.dart';
import '../../../../src/rust/dto/stream_extras.dart';
import '../playback_engine.dart';
import 'embed_event.dart';

const frameScheme = 'frame';
const linesPatience = Duration(seconds: 4);

typedef MatchLines = void Function(
  String url,
  List<List<CueDto>> versions,
  Duration by,
);

typedef AskVersions = Future<List<List<CueDto>>> Function(
  String language,
  List<CueDto> shown,
);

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
  EmbedSubtitles({required this.ask, this.match});

  AskVersions? versions;

  final void Function(String label) ask;
  final MatchLines? match;
  final ValueNotifier<List<SubtitleDto>> tracks = ValueNotifier(const []);
  final ValueNotifier<Map<String, Duration>> shifts = ValueNotifier(const {});
  final ValueNotifier<Map<String, List<CueDto>>> better = ValueNotifier(
    const {},
  );
  List<List<CueDto>> _compared = const [];
  String? _followed;
  final Map<String, List<CueDto>> _lines = {};
  final Map<String, Completer<List<CueDto>>> _awaited = {};

  void reset([AskVersions? next]) {
    versions = next;
    tracks.value = const [];
    shifts.value = const {};
    better.value = const {};
    _followed = null;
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

  void move(EmbedShift? shift) {
    if (shift == null) return;
    final label = shift.label;
    final known =
        label.startsWith('https://') || label.startsWith('$frameScheme:');
    final url = known ? label : frameTrackUrl(label);
    shifts.value = {...shifts.value, url: shift.by};
    if (url != _followed || shift.pick >= _compared.length) return;
    final picked = _compared[shift.pick];
    if (shift.pick == 0 && !better.value.containsKey(url)) return;
    if (!identical(better.value[url], picked)) {
      better.value = {...better.value, url: picked};
    }
  }

  Future<void> follow(String url, List<CueDto> lines, String? language) async {
    if (lines.isEmpty || url == _followed) return;
    _followed = url;
    _compare(url, [lines]);
    final ask = versions;
    if (ask == null || language == null) return;
    final List<List<CueDto>> found;
    try {
      found = await ask(language, lines);
    } on Object {
      return;
    }
    if (url == _followed && found.isNotEmpty) _compare(url, [lines, ...found]);
  }

  void _compare(String url, List<List<CueDto>> all) {
    _compared = all;
    match?.call(url, all, shifts.value[url] ?? Duration.zero);
  }

  Future<List<CueDto>> read(String url) {
    final label = frameTrackLabel(url);
    if (label == null) return Future.error(ArgumentError.value(url));
    final known = _lines[label];
    if (known != null) return Future.value(known);
    final waiting = _awaited.putIfAbsent(label, Completer.new);
    ask(label);
    return waiting.future.timeout(linesPatience);
  }

  void dispose() {
    tracks.dispose();
    shifts.dispose();
    better.dispose();
  }
}

mixin EmbedTold implements LiveSubtitles {
  @protected
  EmbedSubtitles get told;

  @protected
  void hearTold(EmbedEvent event) => switch (event.signal) {
    EmbedSignal.tracks => told.list(event.tracks),
    EmbedSignal.lines => told.hear(event.lines),
    _ => told.move(event.shift),
  };

  @override
  ValueListenable<List<SubtitleDto>> get liveSubtitles => told.tracks;

  @override
  ValueListenable<Map<String, Duration>> get heardShifts => told.shifts;

  @override
  Future<List<CueDto>> linesOf(String url) => told.read(url);

  @override
  ValueListenable<Map<String, List<CueDto>>> get betterLines => told.better;

  @override
  void follow(String url, List<CueDto> lines, String? language) =>
      unawaited(told.follow(url, lines, language));
}
