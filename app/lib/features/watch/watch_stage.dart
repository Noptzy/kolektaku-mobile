import 'package:flutter/widgets.dart';

import '../../platform/pip.dart';
import '../../src/rust/dto/settings.dart';
import '../../src/rust/dto/sources.dart';
import '../detail/episode_info_map.dart';
import 'auto_next_banner.dart';
import 'controls_visibility.dart';
import 'covered_pause.dart';
import 'player/player_room.dart';
import 'player/player_tools.dart';
import 'player/standby_panel.dart';
import 'player/watch_player_view.dart';
import 'voice_choices.dart';
import 'watch_controller.dart';
import 'watch_failure.dart';
import 'watch_labels.dart';
import 'watch_more.dart';
import 'watch_request.dart';

class WatchStage extends StatelessWidget {
  const WatchStage({
    super.key,
    required this.controller,
    required this.controls,
    required this.request,
    required this.infos,
    required this.settings,
    required this.fullscreen,
    required this.onFullscreen,
    required this.onBack,
    required this.servers,
    required this.pip,
    required this.onEpisodes,
    this.year,
    this.away = false,
  });

  final WatchController controller;
  final ControlsVisibility controls;
  final WatchRequest request;
  final EpisodeInfos infos;
  final SettingsDto settings;
  final bool fullscreen;
  final VoidCallback onFullscreen;
  final VoidCallback onBack;
  final WatchServers servers;
  final PipHost pip;
  final VoidCallback onEpisodes;
  final int? year;
  final bool away;

  VoidCallback? _goTo(UnitDto? unit) =>
      unit == null ? null : () => controller.goTo(unit);

  VoidCallback? _serverSheet(BuildContext context) =>
      servers.offered ? () => servers.openSheet(context) : null;

  String get _line =>
      playerLine(request, infos, controller.current, year: year);

  Widget _standby(
    BuildContext context, {
    String? message,
    String? detail,
    VoidCallback? onRetry,
  }) => StandbyPanel(
    title: request.title,
    line: _line,
    imageUrl: watchBackdrop(request, infos, controller.current),
    fullscreen: fullscreen,
    onBack: onBack,
    message: message,
    detail: detail,
    onRetry: onRetry,
    onServer: _serverSheet(context),
  );

  @override
  Widget build(BuildContext context) => CoveredPause(
    controller: controller,
    child: ClipRRect(
      borderRadius: PlayerRoom.of(context, fullscreen: fullscreen).corners,
      child: _content(context),
    ),
  );

  Widget _content(BuildContext context) {
    final session = controller.session;
    if (controller.error != null) {
      return _standby(
        context,
        message: 'Episode tidak bisa dibuka',
        detail: watchFailureMessage(controller.error),
        onRetry: controller.load,
      );
    }
    if (session == null || away) return _standby(context);
    final next = controller.next;
    return Stack(
      fit: StackFit.expand,
      children: [
        WatchPlayerView(
          session: session,
          title: request.title,
          episodeLine: _line,
          fullscreen: fullscreen,
          showChrome: !controller.inPip,
          controlsVisible: controls.visible,
          onToggleControls: controls.toggle,
          onInteract: controls.interacted,
          onMenu: controls.pin,
          onFullscreen: onFullscreen,
          onBack: onBack,
          onServer: _serverSheet(context),
          notice: controller.notice,
          audioPage: voicePage(controller.loaded, servers.apply),
          deeds: watchDeeds(
            controller: controller,
            pip: pip,
            onEpisodes: fullscreen && controller.units.isNotEmpty
                ? onEpisodes
                : null,
          ),
          extra: servers.offered ? () => [servers.asChoice()] : noChoices,
          settings: settings,
          onPrevious: _goTo(controller.previous),
          onNext: _goTo(next),
        ),
        if (next != null && !controller.inPip)
          AutoNextBanner(
            autoNext: controller.autoNext,
            label: 'Episode berikutnya',
            room: PlayerRoom.of(context, fullscreen: fullscreen),
          ),
      ],
    );
  }
}
