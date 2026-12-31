import 'package:flutter/widgets.dart';

import '../../platform/desktop/served_web_view.dart';
import '../../platform/trailer_embed.dart';
import '../../src/rust/dto/credits.dart';
import '../watch/player/stream_spinner.dart';
import 'trailer_cover.dart';

class WindowsTrailerPlayer extends StatefulWidget {
  const WindowsTrailerPlayer({super.key, required this.trailer});

  final TrailerDto trailer;

  @override
  State<WindowsTrailerPlayer> createState() => _WindowsTrailerPlayerState();
}

class _WindowsTrailerPlayerState extends State<WindowsTrailerPlayer> {
  bool _ready = false;
  bool _failed = false;
  Object? _code;

  void _fail([Object? code]) {
    if (!mounted) return;
    setState(() {
      _failed = true;
      _code = code;
    });
  }

  @override
  Widget build(BuildContext context) {
    final TrailerDto(:site, :videoId, :thumbnailUrl) = widget.trailer;
    final html = trailerPageHtml(site, videoId);
    if (html == null || _failed) return TrailerUnavailable(code: _code);
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF000000)),
        TrailerBackdrop(url: thumbnailUrl, visible: !_ready),
        ServedWebView(
          key: const Key('trailer-webview'),
          address: '$trailerAppOrigin/trailer',
          html: html,
          allows: (target) => trailerNavigationAllowed(site, target),
          handlers: {trailerErrorHandler: (codes) => _fail(codes.firstOrNull)},
          onLoaded: (_) {
            if (mounted) setState(() => _ready = true);
          },
          onBroken: _fail,
        ),
        if (!_ready) const Center(child: StreamSpinner()),
      ],
    );
  }
}
