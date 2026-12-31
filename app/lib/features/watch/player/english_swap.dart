import 'dart:async';

import '../../../src/rust/dto/cues.dart';
import '../../../src/rust/dto/stream.dart';
import '../../../src/rust/dto/stream_extras.dart';
import 'subtitle_coverage.dart';
import 'subtitle_cues.dart';
import 'subtitle_retry.dart';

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
  final SubtitleRetry _return = SubtitleRetry();
  bool _due = false;
  bool _closed = false;

  void allow() {
    _return.reset();
    _due = true;
  }

  void forbid() {
    _return.reset();
    _due = false;
  }

  Future<void> onLength(Duration length) async {
    final track = current();
    if (_closed || !_due || track == null || length <= Duration.zero) return;
    final lines = cues().cues.value;
    if (lines.isEmpty) return;
    _due = false;
    if (!stopsEarly(lines, length)) return;
    await _swap(
      track,
      incompleteSubtitleNotice,
      (whole) => lastLineOf(whole) > lastLineOf(lines),
    );
  }

  Future<void> onStuck(SubtitleDto track) async {
    final translation = cues().settings.translation;
    if (englishInstead(available(), track, translation) == null) {
      cues()
        ..slow.stop()
        ..notice.value ??= stuckSubtitleNotice;
      return;
    }
    await _swap(track, missingSubtitleNotice, (whole) => whole.isNotEmpty);
    if (current() != track) _awaitOwn(track);
  }

  void _awaitOwn(SubtitleDto own) {
    final wait = returnWait(_return.tries);
    final standIn = current();
    if (_closed || wait == null || standIn == null) return;
    _return.after(wait, () => unawaited(_tryOwn(own, standIn)));
  }

  Future<void> _tryOwn(SubtitleDto own, SubtitleDto standIn) async {
    final lines = await cues().fetch.linesOrNone(own, headers());
    if (_closed || current() != standIn) return;
    if (lines == null || lines.isEmpty) return _awaitOwn(own);
    allow();
    cues().notice.value = null;
    await select(own);
  }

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

  void dispose() {
    _closed = true;
    _return.reset();
  }
}
