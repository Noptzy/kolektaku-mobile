import '../../../src/rust/dto/cues.dart';
import '../../../src/rust/dto/stream.dart';
import '../../../src/rust/dto/stream_extras.dart';
import 'cue_loading.dart';

const _failedPlan = CuePlanDto(cues: [], translated: false, failed: true);

class CueFetch {
  CueFetch({required this.loader, required this.position});

  final CueLoader loader;
  final Duration Function() position;

  Future<List<CueDto>> lines(
    SubtitleDto track,
    List<HeaderDto> headers,
  ) async => (await loader(_ask(track, headers, translate: false))).cues;

  Future<List<CueDto>?> linesOrNone(
    SubtitleDto track,
    List<HeaderDto> headers,
  ) async {
    try {
      return await lines(track, headers);
    } on Object {
      return null;
    }
  }

  Future<CuePlanDto> translated(
    SubtitleDto track,
    List<HeaderDto> headers,
    List<CueDto> lines,
  ) async {
    try {
      final ask = _ask(track, headers, translate: true);
      return await loader(ask.withLines(lines));
    } on Object {
      return _failedPlan;
    }
  }

  CueRequest _ask(
    SubtitleDto track,
    List<HeaderDto> headers, {
    required bool translate,
  }) => CueRequest(
    url: track.url,
    headers: headers,
    language: track.language,
    positionMs: position().inMilliseconds,
    translate: translate,
  );
}
