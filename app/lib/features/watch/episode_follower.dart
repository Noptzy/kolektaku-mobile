import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/sources.dart';
import '../detail/episode_window.dart';
import 'watch_scroll.dart';

const _mostLooks = 40;
const _nearTop = 3;

class EpisodeFollower {
  final ScrollController scroll = ScrollController();
  final GlobalKey playing = GlobalKey();
  double? _followed;
  int _count = 0;

  void follow(double current, List<UnitDto> units) {
    final count = units.length;
    if (count == 0 || (current == _followed && count == _count)) return;
    final instant = _followed == null;
    _followed = current;
    _count = count;
    final sorted = sortedUnits(units, descending: false);
    final at = indexOfNumber(sorted, current) ?? 0;
    if (instant && at < _nearTop) return;
    _afterFrame(() => _reveal(instant, _mostLooks));
  }

  void dispose() => scroll.dispose();

  void _afterFrame(VoidCallback then) {
    WidgetsBinding.instance.addPostFrameCallback((_) => then());
    WidgetsBinding.instance.scheduleFrame();
  }

  void _reveal(bool instant, int looks) {
    if (!scroll.hasClients) return;
    final position = scroll.position;
    final box = playing.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) {
      final further = position.pixels + position.viewportDimension;
      if (looks == 0 || position.pixels >= position.maxScrollExtent) return;
      scroll.jumpTo(further.clamp(0.0, position.maxScrollExtent));
      _afterFrame(() => _reveal(instant, looks - 1));
      return;
    }
    final target = scrollTargetFor(
      top: RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset,
      height: box.size.height,
      offset: position.pixels,
      viewport: position.viewportDimension,
      maxExtent: position.maxScrollExtent,
    );
    if (target == null) return;
    if (instant) {
      scroll.jumpTo(target);
    } else {
      scroll.animateTo(
        target,
        duration: Motion.regular,
        curve: Curves.easeOutCubic,
      );
    }
  }
}
