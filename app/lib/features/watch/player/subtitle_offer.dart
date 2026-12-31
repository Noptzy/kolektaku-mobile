import 'package:flutter/foundation.dart';

import '../../../src/rust/dto/settings.dart';
import '../../../src/rust/dto/stream_extras.dart';
import 'subtitle_logic.dart';

class SubtitleOffer {
  SubtitleOffer(this.settings);

  final SettingsDto settings;
  final ValueNotifier<List<SubtitleDto>> tracks = ValueNotifier(const []);
  List<SubtitleDto> _own = const [];
  List<SubtitleDto> _live = const [];
  List<SubtitleDto> _spare = const [];
  SubtitleDto? _choice;
  bool _decided = false;

  void useOwn(List<SubtitleDto> found) {
    _own = found;
    _spare = const [];
    _merge();
  }

  void useLive(List<SubtitleDto> found) {
    _live = found;
    _merge();
  }

  void useSpare(List<SubtitleDto> found) {
    _spare = found;
    _merge();
  }

  void _merge() {
    final known = [..._own, ..._live];
    final spoken = {for (final track in known) track.language};
    tracks.value = [
      ...known,
      for (final track in _spare)
        if (!spoken.contains(track.language)) track,
    ];
  }

  void decide(SubtitleDto? choice) {
    _decided = true;
    _choice = choice;
  }

  SubtitleDto? get wanted {
    final choice = _choice;
    if (_decided && choice == null) return null;
    if (choice != null) {
      for (final track in tracks.value) {
        if (track.label == choice.label && track.language == choice.language) {
          return track;
        }
      }
    }
    return chooseSubtitle(
      tracks.value,
      settings.subtitleLanguage,
      translation: settings.translation,
    );
  }

  void dispose() => tracks.dispose();
}
