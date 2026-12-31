import '../../src/rust/dto/stream.dart';
import 'episode_loader.dart';
import 'player/menu/menu_item.dart';
import 'player/setting_choice.dart';
import 'server_choice.dart';

typedef VoiceChoice = ({String label, ServerChoice choice, bool chosen});

String _voiceName(ServerDto server) =>
    audioName(server.audio) ?? (server.variant == 'dub' ? 'Dub' : 'Suara asli');

List<VoiceChoice> voiceChoices(LoadedEpisode? loaded) {
  if (loaded == null) return const [];
  final playback = loaded.playback;
  if (playback.audioOptions.isNotEmpty) {
    return [
      (
        label: 'Suara asli',
        choice: const PickAudio(null),
        chosen: playback.audio == null,
      ),
      for (final label in playback.audioOptions)
        (
          label: label,
          choice: PickAudio(label),
          chosen: playback.audio == label,
        ),
    ];
  }
  final servers = [
    for (final server in playback.servers)
      if (server.variant != null) server,
  ];
  final current = servers
      .where((server) => server.id == loaded.serverId)
      .map(_voiceName)
      .firstOrNull;
  final names = {for (final server in servers) _voiceName(server)};
  if (names.length < 2) return const [];
  return [
    for (final name in names)
      (
        label: name,
        choice: PickServer(
          servers.firstWhere((server) => _voiceName(server) == name).id,
        ),
        chosen: name == current,
      ),
  ];
}

SettingPage? voicePage(
  LoadedEpisode? loaded,
  void Function(ServerChoice choice) onPick,
) {
  final voices = voiceChoices(loaded);
  if (voices.isEmpty) return null;
  return (close) => PlayerMenuOptions<String>(
    options: [for (final voice in voices) (voice.label, voice.label)],
    selected:
        voices
            .where((voice) => voice.chosen)
            .map((one) => one.label)
            .firstOrNull ??
        '',
    onPicked: (label) {
      close();
      final picked = voices.firstWhere((voice) => voice.label == label);
      if (!picked.chosen) onPick(picked.choice);
    },
  );
}
