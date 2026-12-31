import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/widgets.dart';

import '../../core/theme/kolektaku_tokens.dart';
import 'reader_look.dart';
import 'reader_zoom.dart';
import 'scroll_anchor.dart';
import 'spread_plan.dart';
import 'stack_metrics.dart';

bool startsMoving(ScrollNotification notice) =>
    notice is UserScrollNotification &&
    notice.direction != ScrollDirection.idle;

class ReaderPlace {
  ReaderPlace({required this.onSpot});

  final void Function(int chapter, int page) onSpot;
  final StackMetrics metrics = StackMetrics();
  late final ScrollAnchor anchor = ScrollAnchor(metrics: metrics);
  ScrollController scroll = ScrollController();
  PageController sheets = PageController();
  List<Spread> spreads = const [];
  ReaderLook look = plainLook;
  double width = 0;
  bool _pinched = false;

  void open(int pages, {required int at}) {
    metrics.reset(pages);
    _layOut(0, at);
  }

  void append(int pages) {
    metrics.append(pages);
    _plan();
  }

  void dress(ReaderLook next, {required StackSpot at}) {
    if (next == look) return;
    look = next;
    if (metrics.chapters > 0) _layOut(at.chapter, at.page);
  }

  void resize(double next) {
    final before = width;
    width = next;
    if (before == 0 || before == next || !scroll.hasClients) return;
    if (metrics.chapters == 0) return;
    final from = scroll.position.pixels;
    final spot = metrics.locate(from, before);
    final heights = metrics.heightsOf(spot.chapter);
    final into = from - metrics.offsetOf(spot.chapter, spot.page, before);
    final share = into / heights.heightOf(spot.page, before);
    final target =
        metrics.offsetOf(spot.chapter, spot.page, next) +
        share * heights.heightOf(spot.page, next);
    WidgetsBinding.instance.addPostFrameCallback((_) => _jump(target));
  }

  void follow(ReaderZoom zoom, {required double view}) {
    if (zoom.pinching && !_pinched) anchor.hold(scroll);
    _pinched = zoom.pinching;
    anchor.followZoom(
      scroll,
      zoom.zoom,
      view: view,
      fromY: zoom.fromY,
      toY: zoom.focalY,
    );
  }

  bool turn(int step) {
    if (!sheets.hasClients) return false;
    final next = (sheets.page ?? 0).round() + step;
    if (next < 0 || next >= spreads.length) return false;
    sheets.jumpToPage(next);
    return true;
  }

  void glide(double share) {
    if (!scroll.hasClients) return;
    final position = scroll.position;
    scroll.animateTo(
      (position.pixels + share * position.viewportDimension).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
      duration: Motion.quick,
      curve: Motion.out,
    );
  }

  void seek(int chapter, int page) {
    if (!look.paged) return _jump(metrics.offsetOf(chapter, page, width));
    if (sheets.hasClients) {
      sheets.jumpToPage(spreadAt(spreads, chapter: chapter, page: page));
    }
  }

  void heard(ScrollNotification notice) {
    if (notice is! ScrollUpdateNotification &&
        notice is! ScrollEndNotification) {
      return;
    }
    final spot = metrics.spotAt(notice.metrics, width);
    onSpot(spot.chapter, spot.page);
  }

  void learn(StackSpot spot, double aspect, {required StackSpot reading}) =>
      anchor.keepPlace(
        scroll: scroll,
        width: width,
        chapter: spot.chapter,
        index: spot.page,
        aspect: aspect,
        above:
            spot.chapter < reading.chapter ||
            (spot.chapter == reading.chapter && spot.page < reading.page),
      );

  void turned(int index) {
    final spread = spreads[index];
    onSpot(spread.chapter, spread.last);
  }

  void dispose() {
    scroll.dispose();
    sheets.dispose();
  }

  void _jump(double target) {
    if (!scroll.hasClients) return;
    scroll.jumpTo(target.clamp(0, scroll.position.maxScrollExtent));
  }

  void _plan() => spreads = spreadsOf([
    for (var chapter = 0; chapter < metrics.chapters; chapter++)
      metrics.pagesOf(chapter),
  ], each: look.each);

  void _layOut(int chapter, int page) {
    _plan();
    final (oldScroll, oldSheets) = (scroll, sheets);
    scroll = ScrollController(
      initialScrollOffset: metrics.offsetOf(chapter, page, width),
    );
    sheets = PageController(
      initialPage: spreadAt(spreads, chapter: chapter, page: page),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldScroll.dispose();
      oldSheets.dispose();
    });
  }
}
