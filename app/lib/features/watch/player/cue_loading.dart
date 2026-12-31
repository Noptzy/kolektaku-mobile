import '../../../src/rust/api/subtitle.dart' as core;
import '../../../src/rust/dto/cues.dart';
import '../../../src/rust/dto/stream.dart';
import 'playback_engine.dart';

class CueRequest {
  const CueRequest({
    required this.url,
    required this.headers,
    required this.language,
    required this.positionMs,
    required this.translate,
    this.lines,
  });

  final String url;
  final List<HeaderDto> headers;
  final String? language;
  final int positionMs;
  final bool translate;
  final List<CueDto>? lines;

  CueRequest withLines(List<CueDto> found) => CueRequest(
    url: url,
    headers: headers,
    language: language,
    positionMs: positionMs,
    translate: translate,
    lines: found,
  );
}

typedef CueLoader = Future<CuePlanDto> Function(CueRequest request);

Future<CuePlanDto> loadCuesFromCore(CueRequest request) {
  final lines = request.lines;
  final positionMs = BigInt.from(request.positionMs);
  if (lines != null) {
    return core.arrangeCues(
      lines: lines,
      language: request.language,
      positionMs: positionMs,
      translate: request.translate,
    );
  }
  return core.fetchCues(
    url: request.url,
    headers: request.headers,
    language: request.language,
    positionMs: positionMs,
    translate: request.translate,
  );
}

CueLoader cueLoaderFor(PlaybackEngine engine, CueLoader plain) {
  if (engine is! LiveSubtitles) return plain;
  final live = engine as LiveSubtitles;
  return (request) async {
    if (request.lines != null) return plain(request);
    final own = live.liveSubtitles.value.any(
      (track) => track.url == request.url,
    );
    final lines =
        live.betterLines.value[request.url] ??
        (own ? await live.linesOf(request.url) : null);
    return plain(lines == null ? request : request.withLines(lines));
  };
}
