import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../data/providers/settings_providers.dart';
import '../../platform/pip.dart';
import '../../platform/screen_awake.dart';
import '../../src/rust/dto/settings.dart';
import '../detail/episode_info_map.dart';
import 'controls_visibility.dart';
import 'episode_follower.dart';
import 'episode_loader.dart';
import 'player/device_engine.dart';
import 'player/fullscreen_mode.dart';
import 'player/playback_engine.dart';
import 'player/player_extras.dart';
import 'server_flow.dart';
import 'watch_controller.dart';
import 'watch_details.dart';
import 'watch_hold.dart';
import 'watch_keys.dart';
import 'watch_layout.dart';
import 'watch_more.dart';
import 'watch_progress.dart';
import 'watch_resume_sheet.dart';
import 'watch_request.dart';
import 'watch_shelf.dart';
import 'watch_stage.dart';

part 'watch_screen_state.dart';

class WatchScreen extends StatefulWidget {
  const WatchScreen({
    super.key,
    required this.request,
    this.loader,
    this.engineFactory = devicePlaybackEngine,
    this.progress = const CoreWatchProgress(),
    this.fullscreen = const DeviceFullscreenMode(),
    this.pip,
    this.awake,
    this.autoNextDelay = const Duration(seconds: 5),
    this.episodeInfos = const {},
    this.episodeArt,
    this.settings = defaultSettings,
    this.cueLoader,
    this.sourceNames = const {},
    this.sourceSummaries = const {},
    this.linkedSources = const [],
    this.shelf = const WatchShelf(),
    this.online = true,
  });

  final WatchRequest request;
  final EpisodeLoader? loader;
  final PlaybackEngine Function() engineFactory;
  final WatchProgress progress;
  final FullscreenMode fullscreen;
  final PipHost? pip;
  final ScreenAwake? awake;
  final Duration autoNextDelay;
  final EpisodeInfos episodeInfos;
  final String? episodeArt;
  final SettingsDto settings;
  final CueLoader? cueLoader;
  final Map<String, String> sourceNames;
  final Map<String, String> sourceSummaries;
  final List<String> linkedSources;
  final WatchShelf shelf;
  final bool online;

  @override
  State<WatchScreen> createState() => _WatchScreenState();
}
