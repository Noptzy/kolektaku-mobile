import 'package:flutter/widgets.dart';

import '../detail/episode_info_map.dart' show numberBadge;
import 'page_image.dart';
import 'quiet_bars.dart';
import 'reader_controller.dart';
import 'reader_divider.dart';
import 'reader_glass_bars.dart';
import 'reader_layers.dart';
import 'reader_look.dart';
import 'reader_pages.dart';
import 'reader_place.dart';
import 'reader_sheets.dart';
import 'reader_turns.dart';
import 'reader_zoom.dart';
import 'spread_plan.dart';
import 'zoom_surface.dart';

class ReaderView extends StatelessWidget {
  const ReaderView({
    super.key,
    required this.controller,
    required this.place,
    required this.zoom,
    required this.bars,
    required this.imageFor,
    required this.onAspect,
    required this.onScroll,
    required this.onSide,
    required this.onBack,
    required this.onLook,
    required this.onChapters,
    this.onPrevious,
    this.onNext,
  });

  final ReaderController controller;
  final ReaderPlace place;
  final ReaderZoom zoom;
  final QuietBars bars;
  final PageImageFactory imageFor;
  final void Function(int chapter, int index, double aspect) onAspect;
  final bool Function(ScrollNotification notification) onScroll;
  final ValueChanged<int> onSide;
  final VoidCallback onBack;
  final VoidCallback onLook;
  final VoidCallback onChapters;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final page = controller.page;
    final total = controller.total;
    final paged = place.look.paged;
    return ReaderLayers(
      bars: bars,
      share: total <= 1 ? 1 : page / (total - 1),
      onSide: paged ? onSide : null,
      head: ReaderHead(
        title: controller.request.title,
        chapter: 'Chapter ${numberBadge(controller.current)}',
        onBack: onBack,
        onLook: onLook,
        onChapters: controller.units.isEmpty ? null : onChapters,
      ),
      foot: ReaderFoot(
        counter: spreadCounter(page, total, each: place.look.each),
        page: page,
        total: total,
        onSeek: (page) => place.seek(controller.visible, page),
        onPrevious: onPrevious,
        onNext: onNext,
      ),
      pages: paged ? _sheets() : _strip(),
    );
  }

  Widget _sheets() => ReaderSheets(
    chapters: controller.chapters,
    spreads: place.spreads,
    look: place.look,
    pages: place.sheets,
    imageFor: imageFor,
    dividerAt: (chapter) => readerDivider(controller, chapter),
    onTurned: place.turned,
  );

  Widget _strip() => ZoomSurface(
    model: zoom,
    builder: (context, side) {
      final screen = MediaQuery.sizeOf(context).width;
      return ReaderPages(
        chapters: controller.chapters,
        scroll: place.scroll,
        metrics: place.metrics,
        imageFor: imageFor,
        dividerAt: (chapter) => readerDivider(controller, chapter),
        onAspect: onAspect,
        onScroll: onScroll,
        pageWidth: zoom.decodeWidthOf(screen),
        side: side,
        physics: zoom.pinching
            ? const NeverScrollableScrollPhysics()
            : const WheelUnlessSizing(),
      );
    },
  );
}
