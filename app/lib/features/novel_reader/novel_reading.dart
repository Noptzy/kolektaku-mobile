import 'package:flutter/widgets.dart';

import '../../src/rust/dto/sources.dart';
import '../detail/episode_info_map.dart' show numberBadge;
import '../reader/quiet_bars.dart';
import '../reader/reader_layers.dart';
import 'highlight_actions.dart';
import 'novel_blocks.dart';
import 'novel_chrome.dart';
import 'novel_controller.dart';
import 'reading_look.dart';

class NovelReading extends StatelessWidget {
  const NovelReading({
    super.key,
    required this.controller,
    required this.highlights,
    required this.scroll,
    required this.listKey,
    required this.bars,
    required this.look,
    required this.imageFor,
    required this.onScroll,
    required this.onSeek,
    required this.onBack,
    required this.onLook,
    required this.onChapters,
    required this.onGo,
  });

  final NovelController controller;
  final HighlightActions highlights;
  final ScrollController scroll;
  final Key listKey;
  final QuietBars bars;
  final NovelLook look;
  final NovelImageFactory imageFor;
  final NotificationListenerCallback<ScrollNotification> onScroll;
  final ValueChanged<int> onSeek;
  final VoidCallback onBack;
  final VoidCallback onLook;
  final VoidCallback onChapters;
  final ValueChanged<UnitDto> onGo;

  String _heading(int chapter) =>
      'Chapter ${numberBadge(controller.chapters[chapter].unit.number)}';

  @override
  Widget build(BuildContext context) => ReaderLayers(
    bars: bars,
    share: novelPercent(controller.block, controller.total) / 100,
    head: novelHead(
      controller,
      onBack: onBack,
      onLook: onLook,
      onChapters: onChapters,
    ),
    foot: novelFoot(controller, onSeek: onSeek, onGo: onGo),
    pages: NotificationListener<ScrollNotification>(
      onNotification: onScroll,
      child: NovelBlockList(
        listKey: listKey,
        scroll: scroll,
        chapters: [
          for (var i = 0; i < controller.chapters.length; i++)
            controller.blocksOf(i),
        ],
        look: look,
        headingOf: _heading,
        dividerAt: (chapter) =>
            novelDivider(context, controller, chapter, ink: look.tone.ink),
        onTap: bars.toggle,
        imageFor: imageFor,
        marksFor: highlights.marksFor,
        onHighlight: (chapter, block, start, end, quote) =>
            highlights.add(context, chapter, block, start, end, quote),
        onTapMark: (chapter, id) => highlights.askRemove(context, chapter, id),
      ),
    ),
  );
}
