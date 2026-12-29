import '../../../src/rust/dto/cues.dart';
import '../../../src/rust/dto/stream.dart';
import '../../../src/rust/dto/stream_extras.dart';
import 'subtitle_coverage.dart';
import 'subtitle_cues.dart';

class EnglishSwap {
  EnglishSwap({
    required this.cues,
    required this.available,
    required this.current,
    required this.headers,
    required this.select,
  });

  final SubtitleCues Function() cues;
  final List<SubtitleDto> Function() available;
  final SubtitleDto? Function() current;
  final List<HeaderDto> Function() headers;
  final Future<void> Function(SubtitleDto track) select;
  bool due = false;
  bool _closed = false;

  Future<void> onLength(Duration length) async {
    final track = current();
    if (_closed || !due || track == null || length <= Duration.zero) return;
    final lines = cues().cues.value;
    if (lines.isEmpty) return;
    due = false;
    if (!stopsEarly(lines, length)) return;
    await _swap(
      track,
      incompleteSubtitleNotice,
      (whole) => lastLineOf(whole) > lastLineOf(lines),
    );
  }

  Future<void> onStuck(SubtitleDto track) =>
      _swap(track, missingSubtitleNotice, (whole) => whole.isNotEmpty);

  Future<void> _swap(
    SubtitleDto track,
    String notice,
    bool Function(List<CueDto> whole) better,
  ) async {
    final settings = cues().settings;
    final english = englishInstead(available(), track, settings.translation);
    if (english == null) return;
    final whole = await cues().fetch.linesOrNone(english, headers());
    if (_closed || current() != track || whole == null || !better(whole)) {
      return;
    }
    await select(english);
    if (!_closed) cues().notice.value ??= notice;
  }

  void dispose() => _closed = true;
}
