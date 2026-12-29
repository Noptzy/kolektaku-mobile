import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../src/rust/dto/settings.dart';
import 'player_menus.dart';
import 'player_session.dart';
import 'setting_choice.dart';
import 'subtitle_choices.dart';

export 'setting_choice.dart';

String resolutionValue(PlayerSession session) {
  final sources = session.sources;
  if (sources.length > 1) return sources[session.quality.value].label;
  final chosen = session.extras.trackId.value;
  return session.extras.tracks.value
      .where((track) => track.id == chosen)
      .map((track) => track.label)
      .followedBy(const ['Otomatis'])
      .first;
}

Listenable settingChanges(PlayerSession session) => Listenable.merge([
  session.quality,
  session.extras.tracks,
  session.extras.trackId,
  session.extras.offer.tracks,
  session.extras.subtitle,
  session.extras.subtitleShift,
  session.extras.subtitleCues.status,
  session.extras.subtitleCues.waiting,
  session.extras.subtitleCues.showingOriginal,
]);

bool hasResolutions(PlayerSession session) =>
    session.sources.length > 1 || session.extras.tracks.value.length > 1;

List<SettingChoice> settingChoices({
  required PlayerSession session,
  required VoidCallback onInteract,
  SettingPage? audioPage,
  String? audioLabel,
  SettingsDto? look,
}) {
  final speed = session.engine.snapshot.value.speed;
  return [
    if (hasResolutions(session))
      (
        id: 'quality',
        icon: LucideIcons.monitorPlay,
        label: 'Resolusi',
        title: 'Resolusi',
        value: resolutionValue(session),
        page: (close) => _resolutionPage(session, onInteract, close),
      ),
    ...subtitleChoices(session, look ?? session.settings, onInteract),
    if (audioPage != null)
      (
        id: 'audio',
        icon: LucideIcons.audioLines,
        label: 'Suara',
        title: 'Suara (sub atau dub)',
        value: audioLabel ?? 'Server',
        page: audioPage,
      ),
    (
      id: 'speed',
      icon: LucideIcons.gauge,
      label: 'Kecepatan',
      title: 'Kecepatan',
      value: speedLabel(speed),
      page: (close) => speedOptions(
        current: speed,
        onPicked: (next) {
          session.setSpeed(next);
          onInteract();
          close();
        },
      ),
    ),
  ];
}

Widget _resolutionPage(
  PlayerSession session,
  VoidCallback onInteract,
  VoidCallback close,
) {
  if (session.sources.length > 1) {
    return qualityOptions(
      sources: session.sources,
      current: session.quality.value,
      onPicked: (index) {
        session.selectQuality(index);
        onInteract();
        close();
      },
    );
  }
  return trackOptions(
    tracks: session.extras.tracks.value,
    current: session.extras.trackId.value,
    onPicked: (id) {
      session.extras.pickTrack(id);
      onInteract();
      close();
    },
  );
}
