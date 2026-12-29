import '../../../../platform/stream_resolver.dart';
import '../../../../src/rust/dto/embed.dart';
import '../../../../src/rust/dto/stream.dart';
import '../../../../src/rust/dto/stream_extras.dart';
import 'embed_web_view.dart';

class EmbedPages {
  final Map<String, EmbedPage> _pages = {};

  EmbedPage? pageOf(String url) => _pages[url];

  ResolvedStream keep(String url, EmbedPlaybackDto playback) {
    _pages[url] = (
      html: playback.html,
      allowedHosts: playback.allowedHosts,
      frameScript: playback.frameScript,
    );
    return _streamOf(url, playback.subtitles);
  }

  ResolvedStream _streamOf(String url, List<SubtitleDto> subtitles) =>
      ResolvedStream(
        set: StreamSetDto(
          sources: [
            StreamSourceDto(
              url: url,
              kind: 'embed',
              quality: 0,
              label: 'Otomatis',
              isDefault: true,
            ),
          ],
          headers: const [],
          subtitles: subtitles,
          skips: const [],
        ),
        headers: const {},
      );
}
