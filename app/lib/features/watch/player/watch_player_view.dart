import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../data/providers/settings_providers.dart';
import '../../../src/rust/dto/settings.dart';
import 'double_tap_zones.dart';
import 'engine_view.dart';
import 'player_controls.dart';
import 'player_note.dart';
import 'player_room.dart';
import 'player_session.dart';
import 'player_settings.dart';
import 'player_shade.dart';
import 'player_tools.dart';
import 'skip_button.dart';
import 'subtitle_overlay.dart';
import 'translation_notice.dart';

class WatchPlayerView extends StatelessWidget {
  const WatchPlayerView({
    super.key,
    required this.session,
    required this.title,
    this.episodeLine,
    required this.fullscreen,
    required this.controlsVisible,
    required this.onToggleControls,
    required this.onInteract,
    required this.onFullscreen,
    required this.onBack,
    this.onMenu,
    this.onServer,
    this.deeds = noDeeds,
    this.extra = noChoices,
    this.audioPage,
    this.audioLabel,
    this.showChrome = true,
    this.notice,
    this.onPrevious,
    this.onNext,
    this.settings = defaultSettings,
  });

  final PlayerSession session;
  final String title;
  final String? episodeLine;
  final bool fullscreen;
  final bool controlsVisible;
  final VoidCallback onToggleControls;
  final VoidCallback onInteract;
  final VoidCallback onFullscreen;
  final VoidCallback onBack;
  final ValueChanged<bool>? onMenu;
  final VoidCallback? onServer;
  final MoreDeeds deeds;
  final List<SettingChoice> Function() extra;
  final SettingPage? audioPage;
  final String? audioLabel;
  final bool showChrome;
  final ValueListenable<String?>? notice;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final SettingsDto settings;

  bool get _awake => controlsVisible && showChrome;

  void _togglePlay() {
    session.togglePlay();
    onInteract();
  }

  @override
  Widget build(BuildContext context) {
    final room = PlayerRoom.of(context, fullscreen: fullscreen);
    return MouseRegion(
      cursor: controlsVisible ? MouseCursor.defer : SystemMouseCursors.none,
      onHover: (_) => onInteract(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFF000000)),
          EngineView(engine: session.engine),
          PlayerShade(shown: _awake),
          SubtitleOverlay(
            session: session,
            settings: settings,
            lifted: _awake,
            fullscreen: fullscreen,
          ),
          TranslationNotice(session: session),
          if (showChrome) _zones(),
          _note(),
          if (showChrome) ...[
            _controls(room),
            SkipButton(session: session, room: room, lifted: controlsVisible),
          ],
        ],
      ),
    );
  }

  Widget _zones() => DoubleTapZones(
    step: session.skipStep,
    onTap: onToggleControls,
    onSkip: (delta) {
      session.skip(delta);
      onInteract();
    },
    onTogglePlay: _togglePlay,
    onFullscreen: onFullscreen,
    onHold: (held) => held ? session.holdFast() : session.releaseFast(),
  );

  Widget _controls(PlayerRoom room) => AnimatedOpacity(
    key: const Key('controls-fade'),
    opacity: controlsVisible ? 1 : 0,
    duration: controlsFade,
    child: IgnorePointer(
      ignoring: !controlsVisible,
      child: PlayerControls(
        session: session,
        title: title,
        episodeLine: episodeLine,
        room: room,
        awake: controlsVisible,
        onFullscreen: onFullscreen,
        onBack: onBack,
        onInteract: onInteract,
        onPrevious: onPrevious,
        onNext: onNext,
        tools: PlayerTools(
          session: session,
          onInteract: onInteract,
          onMenu: onMenu,
          audioPage: audioPage,
          audioLabel: audioLabel,
          deeds: deeds,
          extra: extra,
        ),
      ),
    ),
  );

  Widget _note() {
    final snapshot = session.engine.snapshot;
    return ListenableBuilder(
      listenable: Listenable.merge([
        snapshot,
        session.waiting,
        session.failure,
        notice,
      ]),
      builder: (context, _) {
        final problem = session.failure.value;
        if (problem != null) {
          return PlayerNote(
            title: 'Video gagal diputar',
            text: problem,
            onRetry: session.retry,
            onServer: onServer,
          );
        }
        final waiting = session.waiting.value;
        final told = notice?.value ?? (waiting ? session.plan.notice : null);
        if (!waiting && told == null && !snapshot.value.buffering) {
          return const SizedBox.shrink();
        }
        return PlayerNote(busy: true, text: told);
      },
    );
  }
}
