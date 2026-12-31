import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/sources.dart';
import '../detail/episode_window.dart' show episodesPerPart;
import 'watch_scroll.dart';

const _mostLooks = 40;

class EpisodeFollower {
  final ScrollController scroll = ScrollController();
  final GlobalKey playing = GlobalKey();
  double? _followed;
  int _count = 0;

  void follow(double current, List<UnitDto> units) {
    final count = units.length;
    if (count == 0 || (current == _followed && count == _count)) return;
    final first = _followed == null;
    final moved = current != _followed;
    _followed = current;
    _count = count;
    if (!moved || (first && !_hides(current, units))) return;
    _afterFrame(() => _reveal(_mostLooks));
  }

  bool _hides(double current, List<UnitDto> units) =>
      units.length > episodesPerPart &&
      units.any((unit) => unit.number == current);

  void dispose() => scroll.dispose();

  void _afterFrame(VoidCallback then) {
    WidgetsBinding.instance.addPostFrameCallback((_) => then());
    WidgetsBinding.instance.scheduleFrame();
  }

  void _reveal(int looks) {
    if (!scroll.hasClients) return;
    final position = scroll.position;
    final box = playing.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) {
      final further = position.pixels + position.viewportDimension;
      if (looks == 0 || position.pixels >= position.maxScrollExtent) return;
      scroll.jumpTo(further.clamp(0.0, position.maxScrollExtent));
      _afterFrame(() => _reveal(looks - 1));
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
    scroll.animateTo(
      target,
      duration: Motion.regular,
      curve: Curves.easeOutCubic,
    );
  }
}
