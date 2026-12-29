import 'package:flutter/widgets.dart';

import 'embed_event.dart';
import 'embed_link.dart';
import 'embed_web_view.dart';

typedef _Shown = ({EmbedPage page, EmbedLink link, GlobalKey key});

class EmbedFrames {
  EmbedFrames({
    required this.surface,
    required this.onEvent,
    required this.onBroken,
  });

  final EmbedSurface surface;
  final void Function(EmbedEvent event) onEvent;
  final VoidCallback onBroken;
  final ValueNotifier<_Shown?> _shown = ValueNotifier(null);
  bool _closed = false;

  EmbedLink? get link => _shown.value?.link;

  Widget get view => IgnorePointer(
    child: ValueListenableBuilder<_Shown?>(
      valueListenable: _shown,
      builder: (context, shown, _) => shown == null
          ? const SizedBox.shrink()
          : KeyedSubtree(
              key: shown.key,
              child: surface(shown.page, shown.link),
            ),
    ),
  );

  EmbedLink show(EmbedPage page) {
    late final EmbedLink fresh;
    bool current() => !_closed && link == fresh;
    fresh = EmbedLink(
      onEvent: (event) {
        if (current()) onEvent(event);
      },
      onBroken: () {
        if (current()) onBroken();
      },
    );
    _shown.value = (page: page, link: fresh, key: GlobalKey());
    return fresh;
  }

  void close() {
    _closed = true;
    _shown.value = null;
  }
}
