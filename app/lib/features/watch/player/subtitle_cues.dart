import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../src/rust/dto/cues.dart';
import '../../../src/rust/dto/settings.dart';
import '../../../src/rust/dto/stream.dart';
import '../../../src/rust/dto/stream_extras.dart';
import 'cue_fetch.dart';
import 'cue_loading.dart';
import 'slow_sign.dart';
import 'subtitle_retry.dart';
import 'translation_logic.dart';

const growingScheme = 'torrent://';
const growingEvery = Duration(seconds: 15);

class SubtitleCues {
  SubtitleCues({
    required CueLoader loader,
    required this.settings,
    required Duration Function() position,
    this.onStuck,
    this.better,
    this.onShown,
  }) : fetch = CueFetch(loader: loader, position: position) {
    better?.addListener(_reopen);
  }

  final CueFetch fetch;
  final SettingsDto settings;
  final void Function(SubtitleDto track)? onStuck;
  final ValueListenable<Map<String, List<CueDto>>>? better;
  final void Function(SubtitleDto track, List<CueDto> lines)? onShown;

  final ValueNotifier<List<CueDto>> cues = ValueNotifier(const []);
  final ValueNotifier<TranslationStatus> status = ValueNotifier(
    TranslationStatus.none,
  );
  final ValueNotifier<bool> showingOriginal = ValueNotifier(false),
      waiting = ValueNotifier(false);
  final ValueNotifier<String?> notice = ValueNotifier(null);
  final SlowSign slow = SlowSign();

  List<CueDto> _original = const [], _translated = const [];
  SubtitleDto? _track;
  List<HeaderDto> _headers = const [];
  int _request = 0;
  bool _closed = false, _translates = true;
  Timer? _growing;
  final SubtitleRetry _retry = SubtitleRetry();

  bool get canToggleOriginal => status.value == TranslationStatus.translated;

  bool get canTranslate =>
      status.value == TranslationStatus.none &&
      wantsTranslation(_track, settings);

  void newEpisode() => notice.value = null;
  void clear() {
    _growing?.cancel();
    _arrived();
    _request++;
    _track = null;
    cues.value = _original = _translated = const [];
    showingOriginal.value = false;
    status.value = TranslationStatus.none;
  }

  void _arrived() {
    _retry.reset();
    slow.stop();
    waiting.value = false;
  }

  bool _isCurrent(int request) => request == _request && !_closed;

  Future<void> load(
    SubtitleDto track,
    List<HeaderDto> headers, {
    bool translate = true,
  }) async {
    clear();
    _track = track;
    _headers = headers;
    _translates = translate;
    slow.start();
    await _open(track, _request, translate: translate);
  }

  void _reopen() {
    final track = _track;
    if (track == null || !better!.value.containsKey(track.url)) return;
    unawaited(load(track, _headers, translate: _translates));
  }

  Future<void> _open(
    SubtitleDto track,
    int request, {
    required bool translate,
  }) async {
    final growing = track.url.startsWith(growingScheme);
    final found = await fetch.linesOrNone(track, _headers);
    if (!_isCurrent(request)) return;
    if (found == null || (found.isEmpty && !growing)) {
      waiting.value = true;
      _retry.after(
        fetchWait(_retry.tries),
        () => _open(track, request, translate: translate),
      );
      if (_retry.tries >= triesBeforeEnglish) onStuck?.call(track);
      return;
    }
    _arrived();
    _original = found;
    _publish();
    onShown?.call(track, found);
    if (growing) _growing = Timer.periodic(growingEvery, (_) => _grow(request));
    if (translate) await _translate(request);
  }

  Future<void> translateNow() async =>
      canTranslate ? await _translate(_request) : null;

  Future<void> _grow(int request) async {
    final track = _track;
    if (track == null || !_isCurrent(request)) return;
    final found = await fetch.linesOrNone(track, _headers);
    if (found == null || !_isCurrent(request)) return;
    _original = found;
    if (status.value == TranslationStatus.translated) {
      final plan = await fetch.translated(track, _headers, found);
      if (!_isCurrent(request)) return;
      if (plan.translated) _translated = plan.cues;
    }
    _publish();
  }

  Future<void> _translate(int request) async {
    final track = _track;
    if (track == null || !wantsTranslation(track, settings)) return;
    status.value = TranslationStatus.working;
    await _translateNearby(track, request);
    if (!_isCurrent(request)) return;
    final plan = await fetch.translated(track, _headers, _original);
    if (!_isCurrent(request)) return;
    _settle(plan);
    if (!plan.failed) return _retry.reset();
    _retry.after(
      translationWait(plan.retryAtSecs, DateTime.now()),
      () => _translate(request),
    );
  }

  Future<void> _translateNearby(SubtitleDto track, int request) async {
    final mixed = await fetch.nearby(track, _headers, _original);
    if (mixed == null || !_isCurrent(request)) return;
    _translated = mixed;
    status.value = TranslationStatus.translated;
    _publish();
  }

  void _settle(CuePlanDto plan) {
    if (plan.translated) {
      _translated = plan.cues;
      status.value = TranslationStatus.translated;
      _publish();
      return;
    }
    status.value = plan.failed
        ? TranslationStatus.failed
        : TranslationStatus.none;
    if (!plan.failed) return;
    notice.value ??= translationFailedNotice(
      retryAtSecs: plan.retryAtSecs?.toInt(),
    );
  }

  void toggleOriginal() {
    if (!canToggleOriginal) return;
    showingOriginal.value = !showingOriginal.value;
    _publish();
  }

  void _publish() {
    final shown = canToggleOriginal && !showingOriginal.value;
    cues.value = shown ? _translated : _original;
  }

  void dispose() {
    _closed = true;
    _growing?.cancel();
    _retry.reset();
    better?.removeListener(_reopen);
    slow.dispose();
    for (final one in [waiting, cues, status, showingOriginal, notice]) {
      one.dispose();
    }
  }
}
