import '../../../src/rust/dto/cues.dart';
import '../../../src/rust/dto/stream_extras.dart';

const _shortestVideo = Duration(minutes: 10);
const _enough = 0.7;
const incompleteSubtitleNotice =
    'Subtitle Indonesia video ini tidak lengkap, jadi dipakai terjemahan '
    'dari Inggris.';

Duration lastLineOf(List<CueDto> cues) => cues.isEmpty
    ? Duration.zero
    : Duration(milliseconds: cues.last.endMs.toInt());

bool stopsEarly(List<CueDto> cues, Duration length) {
  if (cues.isEmpty || length < _shortestVideo) return false;
  return lastLineOf(cues) < length * _enough;
}

SubtitleDto? fullEnglish(List<SubtitleDto> tracks) => tracks
    .where((track) => track.language == 'en' && track.variant == 'full')
    .firstOrNull;
