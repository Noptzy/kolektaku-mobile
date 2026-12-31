import '../../../src/rust/dto/cues.dart';
import '../../../src/rust/dto/settings.dart';
import '../../../src/rust/dto/stream_extras.dart';
import 'translation_logic.dart';

const _shortestVideo = Duration(minutes: 10);
const _enough = 0.7;
const incompleteSubtitleNotice =
    'Subtitle Indonesia video ini tidak lengkap, jadi dipakai terjemahan '
    'dari Inggris.';

const missingSubtitleNotice =
    'Subtitle Indonesia video ini gagal dimuat, jadi dipakai terjemahan '
    'dari Inggris.';

const stuckSubtitleNotice =
    'Subtitle ini gagal dimuat. Coba pilih bahasa lain.';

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

SubtitleDto? englishInstead(
  List<SubtitleDto> tracks,
  SubtitleDto track,
  TranslationLanguageDto translation,
) {
  final own = trackLanguageOf(translation);
  final english = fullEnglish(tracks);
  final replaceable = own != null && own != 'en' && track.language == own;
  return replaceable ? english : null;
}
