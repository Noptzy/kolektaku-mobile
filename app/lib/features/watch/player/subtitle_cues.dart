import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../src/rust/dto/cues.dart';
import '../../../src/rust/dto/settings.dart';
import '../../../src/rust/dto/stream.dart';
import '../../../src/rust/dto/stream_extras.dart';
import 'cue_fetch.dart';
import 'cue_loading.dart';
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
  }) : fetch = CueFetch(loader: loader, position: position);

  final CueFetch fetch;
  final SettingsDto settings;
  final void Function(SubtitleDto track)? onStuck;

  final ValueNotifier<List<CueDto>> cues = ValueNotifier(const []);
  final ValueNotifier<TranslationStatus> status = ValueNotifier(
    TranslationStatus.none,
  );
  final ValueNotifier<bool> showingOriginal = ValueNotifier(false);
  final ValueNotifier<String?> notice = ValueNotifier(null);
  final ValueNotifier<bool> waiting = ValueNotifier(false);

  List<CueDto> _original = const [];
  List<CueDto> _translated = const [];
  SubtitleDto? _track;
  List<HeaderDto> _headers = const [];
  int _request = 0;
  bool _closed = false;
  Timer? _growing;
  final SubtitleRetry _retry = SubtitleRetry();

  bool get canToggleOriginal => status.value == TranslationStatus.translated;

  bool get canTranslate {
    final track = _track;
    return track != null &&
        status.value == TranslationStatus.none &&
        _wantsTranslation(track);
  }

  void newEpisode() {
    notice.value = null;
  }

  void clear() {
    _growing?.cancel();
    _growing = null;
    _retry.reset();
    waiting.value = false;
    _request++;
    _track = null;
    _original = const [];
    _translated = const [];
    cues.value = const [];
    showingOriginal.value = false;
    status.value = TranslationStatus.none;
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
    await _open(track, _request, translate: translate);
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
      if (_retry.tries == triesBeforeEnglish) onStuck?.call(track);
      return;
    }
    waiting.value = false;
    _retry.reset();
    _original = found;
    _publish();
    if (growing) {
      _growing = Timer.periodic(growingEvery, (_) => _grow(request));
    }
    if (translate) await _translate(request);
  }

  Future<void> translateNow() async {
    if (!canTranslate) return;
    await _translate(_request);
  }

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
    if (track == null || !_wantsTranslation(track)) return;
    status.value = TranslationStatus.working;
    final plan = await fetch.translated(track, _headers, _original);
    if (!_isCurrent(request)) return;
    _settle(plan);
    if (!plan.failed) return _retry.reset();
    _retry.after(
      translationWait(plan.retryAtSecs, DateTime.now()),
      () => _translate(request),
    );
  }

  bool _wantsTranslation(SubtitleDto track) {
    return translationIsOn(settings.translation) &&
        track.language != trackLanguageOf(settings.translation);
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
    if (plan.failed && notice.value == null) {
      notice.value = translationFailedNotice(
        retryAtSecs: plan.retryAtSecs?.toInt(),
      );
    }
  }

  void toggleOriginal() {
    if (!canToggleOriginal) return;
    showingOriginal.value = !showingOriginal.value;
    _publish();
  }

  void _publish() {
    final translated = status.value == TranslationStatus.translated;
    cues.value = translated && !showingOriginal.value ? _translated : _original;
  }

  void dispose() {
    _closed = true;
    _growing?.cancel();
    _retry.reset();
    waiting.dispose();
    cues.dispose();
    status.dispose();
    showingOriginal.dispose();
    notice.dispose();
  }
}
