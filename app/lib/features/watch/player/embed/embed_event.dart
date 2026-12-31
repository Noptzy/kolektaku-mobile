import '../../../../src/rust/dto/cues.dart';
import '../spoken_language.dart';

enum EmbedSignal {
  ready,
  play,
  pause,
  seeked,
  time,
  ended,
  error,
  qualities,
  tracks,
  lines,
  deep,
  voices,
  shift,
}

typedef EmbedTrack = ({String label, String? language});

typedef EmbedShift = ({String label, Duration by, int pick});

typedef EmbedLines = ({String label, List<CueDto> cues});

class EmbedEvent {
  const EmbedEvent(
    this.signal, {
    this.at = Duration.zero,
    this.length = Duration.zero,
    this.heights = const [],
    this.tracks = const [],
    this.voices = const [],
    this.lines,
    this.shift,
  });

  final EmbedSignal signal;
  final Duration at;
  final Duration length;
  final List<int> heights;
  final List<EmbedTrack> tracks;
  final List<HeardVoice> voices;
  final EmbedLines? lines;
  final EmbedShift? shift;
}

Duration _seconds(Object? value) {
  if (value is! num || !value.isFinite || value <= 0) return Duration.zero;
  return Duration(milliseconds: (value * 1000).round());
}

List<int> _heights(Object? value) => value is List
    ? [for (final height in value.whereType<num>()) height.toInt()]
    : const [];

List<EmbedTrack> _tracks(Object? value) => [
  if (value is List)
    for (final track in value.whereType<Map<Object?, Object?>>())
      if (track['label'] case final String label when label.isNotEmpty)
        (label: label, language: _language(track['language'])),
];

List<HeardVoice> _voices(Object? value) => [
  if (value is List)
    for (final voice in value.whereType<Map<Object?, Object?>>())
      if (_language(voice['language']) case final language?)
        (language: language, on: voice['on'] == true),
];

String? _language(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return value.split('-').first.toLowerCase();
}

CueDto? _cue(Object? value) {
  if (value is! List || value.length < 3) return null;
  final text = value[2];
  if (text is! String) return null;
  return CueDto(
    startMs: BigInt.from(_seconds(value[0]).inMilliseconds),
    endMs: BigInt.from(_seconds(value[1]).inMilliseconds),
    text: text,
  );
}

EmbedLines? _lines(Object? label, Object? value) {
  if (label is! String || value is! List) return null;
  return (label: label, cues: [for (final line in value) ?_cue(line)]);
}

EmbedShift? _shift(Object? label, Object? by, Object? pick) {
  if (label is! String || by is! num || !by.isFinite) return null;
  return (
    label: label,
    by: Duration(milliseconds: (by * 1000).round()),
    pick: pick is num ? pick.toInt() : 0,
  );
}

EmbedEvent? embedEventOf(List<Object?> arguments) {
  if (arguments.isEmpty) return null;
  final first = arguments.elementAtOrNull(1);
  final second = arguments.elementAtOrNull(2);
  for (final signal in EmbedSignal.values) {
    if (signal.name != arguments.first) continue;
    return EmbedEvent(
      signal,
      at: _seconds(first),
      length: _seconds(second),
      heights: _heights(first),
      tracks: signal == EmbedSignal.tracks ? _tracks(first) : const [],
      voices: signal == EmbedSignal.voices ? _voices(first) : const [],
      lines: _lines(first, second),
      shift: signal == EmbedSignal.shift
          ? _shift(first, second, arguments.elementAtOrNull(3))
          : null,
    );
  }
  return null;
}
