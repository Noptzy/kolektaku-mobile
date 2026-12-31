import '../../../../platform/stream_resolver.dart';
import '../../../../src/rust/dto/embed.dart';
import '../../../../src/rust/dto/stream.dart';
import '../../../../src/rust/dto/stream_extras.dart';
import 'embed_subtitles.dart';
import 'embed_web_view.dart';

class EmbedPages {
  final Map<String, EmbedPage> _pages = {};

  final Map<String, AskVersions> _versions = {};

  EmbedPage? pageOf(String url) => _pages[url];

  AskVersions? versionsOf(String url) => _versions[url];

  ResolvedStream keep(
    String url,
    EmbedPlaybackDto playback, {
    Future<List<SubtitleDto>> Function()? spare,
    AskVersions? versions,
  }) {
    if (versions != null) _versions[url] = versions;
    _pages[url] = (
      html: playback.html,
      allowedHosts: playback.allowedHosts,
      frameScript: playback.frameScript,
    );
    return _streamOf(url, playback.subtitles, spare);
  }

  ResolvedStream _streamOf(
    String url,
    List<SubtitleDto> subtitles,
    Future<List<SubtitleDto>> Function()? spare,
  ) => ResolvedStream(
    spare: spare,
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
