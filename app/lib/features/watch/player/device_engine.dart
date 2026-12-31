import '../../../platform/device_kind.dart';
import 'kit_engine.dart';
import 'playback_engine.dart';
import 'video_player_engine.dart';

PlaybackEngine devicePlaybackEngine() =>
    onWindows ? KitPlaybackEngine() : VideoPlayerEngine();
