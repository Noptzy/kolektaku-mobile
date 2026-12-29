import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../src/rust/dto/cues.dart';
import '../../../src/rust/dto/settings.dart';
import '../../../src/rust/dto/stream.dart';
import '../../../src/rust/dto/stream_extras.dart';
import 'cue_loading.dart';
import 'playback_engine.dart';
import 'skip_logic.dart';
import 'subtitle_coverage.dart';
import 'subtitle_cues.dart';
import 'subtitle_offer.dart';
import 'translation_logic.dart';
import 'video_quality.dart';

export 'cue_loading.dart';

class PlayerExtras {
  PlayerExtras({
    required this.engine,
    required this.settings,
    required this.cueLoader,
    required this.seek,
  }) {
    _live?.addListener(_onLive);
    _liveSubtitles?.addListener(_onLiveSubtitles);
  }

  final PlaybackEngine engine;
  final SettingsDto settings;
  final CueLoader cueLoader;
  final Future<void> Function(Duration target) seek;

  final ValueNotifier<List<VideoQuality>> tracks = ValueNotifier(const []);
  final ValueNotifier<String?> trackId = ValueNotifier(null);
  final ValueNotifier<SubtitleDto?> subtitle = ValueNotifier(null);
  final ValueNotifier<SkipDto?> current = ValueNotifier(null);
  final ValueNotifier<List<SkipDto>> marks = ValueNotifier(const []);

  final ValueNotifier<Duration> subtitleShift = ValueNotifier(Duration.zero);

  late final ValueListenable<List<VideoQuality>>? _live = liveQualitiesOf(
    engine,
  );

  late final ValueListenable<List<SubtitleDto>>? _liveSubtitles =
      liveSubtitlesOf(engine);

  late final SubtitleOffer offer = SubtitleOffer(settings);

  late final SubtitleCues subtitleCues = SubtitleCues(
    loader: cueLoader,
    settings: settings,
    position: () => engine.snapshot.value.position,
  );

  ValueNotifier<List<CueDto>> get cues => subtitleCues.cues;

  List<SubtitleDto> get available => offer.tracks.value;
  List<SkipDto> _skips = const [];
  List<HeaderDto> _headers = const [];
  final Set<String> _taken = {};
  bool _closed = false;
  bool _coverageDue = false;
  bool _picked = false;

  bool get hasSubtitles => available.isNotEmpty;

  void load(StreamSetDto set) {
    offer.useOwn(set.subtitles);
    _skips = set.skips;
    marks.value = set.skips;
    _headers = set.headers;
    _taken.clear();
    current.value = null;
    subtitleCues.newEpisode();
    _coverageDue = true;
    unawaited(selectSubtitle(offer.wanted));
  }

  Future<void> onOpened() async {
    final found = await qualitiesOrNone(engine);
    if (_closed) return;
    trackId.value = null;
    _picked = false;
    await _offer(found);
  }

  void _onLiveSubtitles() {
    if (_closed) return;
    offer.useLive(_liveSubtitles!.value);
    final wanted = offer.wanted;
    if (wanted != subtitle.value) unawaited(selectSubtitle(wanted));
  }

  void _onLive() => unawaited(_offer(_live!.value));

  Future<void> _offer(List<VideoQuality> found) async {
    if (_closed) return;
    tracks.value = found;
    final known = found.any((track) => track.id == trackId.value);
    if (known) return;
    if (trackId.value != null) trackId.value = null;
    if (_picked) return;
    final wanted = preferredTrack(found, settings.quality);
    if (wanted != null) await selectTrack(wanted.id);
  }

  Future<void> pickTrack(String? id) {
    _picked = true;
    return selectTrack(id);
  }

  Future<void> selectTrack(String? id) async {
    if (_closed) return;
    trackId.value = id;
    try {
      await engine.selectQuality(id);
    } on Object {
      trackId.value = null;
    }
  }

  Future<void> selectSubtitle(
    SubtitleDto? track, {
    bool translate = true,
  }) async {
    subtitle.value = track;
    if (track == null) {
      subtitleCues.clear();
      return;
    }
    await subtitleCues.load(track, _headers, translate: translate);
  }

  Future<void> pickSubtitle(SubtitleDto? track) async {
    offer.decide(track);
    _coverageDue = false;
    if (track != null && track == subtitle.value) return;
    await selectSubtitle(track, translate: false);
  }

  Future<void> onLength(Duration length) async {
    final track = subtitle.value;
    final lines = cues.value;
    if (_closed || !_coverageDue || length <= Duration.zero) return;
    if (track == null || lines.isEmpty) return;
    _coverageDue = false;
    final english = fullEnglish(available);
    final own = trackLanguageOf(settings.translation);
    if (english == null || own == null || track.language != own) return;
    if (own == english.language || !stopsEarly(lines, length)) return;
    try {
      final whole = await subtitleCues.peek(english, _headers);
      if (_closed || subtitle.value != track) return;
      if (lastLineOf(whole) <= lastLineOf(lines)) return;
      await selectSubtitle(english);
      if (!_closed) subtitleCues.notice.value ??= incompleteSubtitleNotice;
    } on Object {
      return;
    }
  }

  void onPosition(Duration position) {
    if (_closed) return;
    final range = activeSkip(_skips, position);
    final same =
        range?.kind == current.value?.kind &&
        range?.startMs == current.value?.startMs;
    if (!same) current.value = range;
    if (range == null || !settings.autoSkip) return;
    if (_taken.add(skipKey(range))) unawaited(seek(skipTarget(range)));
  }

  Future<void> skipCurrent() async {
    final range = current.value;
    if (range == null) return;
    _taken.add(skipKey(range));
    current.value = null;
    await seek(skipTarget(range));
  }

  void dispose() {
    _closed = true;
    _live?.removeListener(_onLive);
    _liveSubtitles?.removeListener(_onLiveSubtitles);
    offer.dispose();
    subtitleShift.dispose();
    tracks.dispose();
    trackId.dispose();
    subtitle.dispose();
    subtitleCues.dispose();
    current.dispose();
    marks.dispose();
  }
}
