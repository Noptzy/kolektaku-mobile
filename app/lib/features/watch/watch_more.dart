import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../platform/pip.dart';
import '../downloads/download_playing_button.dart';
import 'player/menu/menu_item.dart';
import 'player/player_settings.dart';
import 'player/player_tools.dart';
import 'server_choice.dart';
import 'server_flow.dart';
import 'watch_controller.dart';
import 'watch_labels.dart';

class WatchServers {
  const WatchServers({
    required this.controller,
    required this.names,
    required this.summaries,
    required this.linked,
  });

  final WatchController controller;
  final Map<String, String> names;
  final Map<String, String> summaries;
  final List<String> linked;

  bool get offered => !controller.request.isFilm;

  void apply(ServerChoice choice) => applyServerChoice(controller, choice);

  Future<void> openSheet(BuildContext context) => changeServer(
    context,
    controller,
    linkedSources: linked,
    sourceNames: names,
    sourceSummaries: summaries,
  );

  SettingChoice asChoice() {
    final playing = playingParts(controller.loaded, names);
    final torrents = torrentsFor(controller);
    return (
      id: 'server',
      icon: LucideIcons.radio,
      label: 'Server',
      title: 'Server',
      value: [?playing.source, ?playing.server].join(' · '),
      page: (close) => serverPage(
        controller,
        linkedSources: linked,
        sourceNames: names,
        sourceSummaries: summaries,
        torrents: torrents,
        onChoice: (choice) {
          close();
          apply(choice);
        },
      ),
    );
  }
}

MoreDeeds watchDeeds({
  required WatchController controller,
  required PipHost pip,
  VoidCallback? onEpisodes,
}) =>
    (close) => [
      if (onEpisodes != null)
        PlayerMenuItem(
          key: const Key('episodes'),
          icon: LucideIcons.listVideo,
          label: 'Daftar episode',
          onTap: () {
            close();
            onEpisodes();
          },
        ),
      if (!controller.request.isFilm && !controller.request.fromDownload)
        DownloadPlayingRow(
          target: playingTarget(controller.request),
          stream: controller.loaded?.stream,
          onStarted: close,
        ),
      if (defaultTargetPlatform == TargetPlatform.android)
        PlayerMenuItem(
          key: const Key('pip'),
          icon: LucideIcons.pictureInPicture2,
          label: 'Gambar dalam gambar',
          onTap: () {
            close();
            pip.enterNow();
          },
        ),
    ];
