import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart' show LucideIcons;

import '../../../core/theme/app_icons.dart';
import '../../../src/rust/dto/settings.dart';
import 'picture_light_page.dart';
import 'playback_engine.dart';
import 'player_menus.dart';
import 'player_session.dart';
import 'setting_choice.dart';
import 'subtitle_choices.dart';
import 'voice_page.dart';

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
  session.extras.subtitleCues.slow,
  session.extras.subtitleCues.showingOriginal,
  ?lightControlOf(session.engine)?.deepColor,
  ?voicesOf(session.engine)?.liveVoices,
]);

const _toolOrder = ['audio', 'subtitle', 'quality', 'speed'];

List<SettingChoice> toolChoices(List<SettingChoice> all) => [
  for (final id in _toolOrder) ...all.where((choice) => choice.id == id),
];

List<SettingChoice> moreChoices(List<SettingChoice> all) => [
  for (final choice in all)
    if (!_toolOrder.contains(choice.id)) choice,
];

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
  final light = lightControlOf(session.engine);
  final voices = voicesOf(session.engine);
  final heard = voices != null && voices.liveVoices.value.length > 1;
  final spokenPage = !heard
      ? audioPage
      : (VoidCallback close) => VoicePage(
          voices: voices,
          onPicked: () {
            onInteract();
            close();
          },
        );
  return [
    if (hasResolutions(session))
      (
        id: 'quality',
        icon: AppIcons.quality,
        label: 'Resolusi',
        title: 'Resolusi',
        value: resolutionValue(session),
        page: (close) => _resolutionPage(session, onInteract, close),
      ),
    ...subtitleChoices(session, look ?? session.settings, onInteract),
    if (light != null)
      (
        id: 'light',
        icon: LucideIcons.sun,
        label: 'Terang gambar',
        title: 'Terang gambar',
        value: pictureLightLabel(
          (look ?? session.settings).pictureLight,
          deep: light.deepColor.value,
        ),
        page: (close) => PictureLightPage(
          control: light,
          onPicked: () {
            onInteract();
            close();
          },
        ),
      ),
    if (spokenPage != null)
      (
        id: 'audio',
        icon: AppIcons.voice,
        label: 'Suara',
        title: 'Suara',
        value: (heard ? voiceNow(voices) : null) ?? audioLabel ?? '',
        page: spokenPage,
      ),
    (
      id: 'speed',
      icon: AppIcons.speed,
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
