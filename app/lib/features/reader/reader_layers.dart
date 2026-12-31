import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../../widgets/glass_surface.dart';
import 'quiet_bars.dart';
import 'reader_button.dart';

const _fade = Duration(milliseconds: 200);
const _slide = Duration(milliseconds: 320);
const _line = 3.0;

class ReaderLayers extends StatelessWidget {
  const ReaderLayers({
    super.key,
    required this.pages,
    required this.head,
    required this.foot,
    required this.bars,
    required this.share,
    this.onSide,
  });

  final Widget pages;
  final Widget head;
  final Widget foot;
  final QuietBars bars;
  final double share;
  final ValueChanged<int>? onSide;

  @override
  Widget build(BuildContext context) {
    final edge = ScreenRoom.of(context).wide ? 16.0 : 12.0;
    final safe = MediaQuery.paddingOf(context);
    final side = onSide;
    return MouseRegion(
      onHover: (event) {
        if (event.delta.distanceSquared > 1) bars.wake();
      },
      child: ListenableBuilder(
        listenable: bars,
        child: pages,
        builder: (context, child) => Stack(
          fit: StackFit.expand,
          children: [
            child!,
            Positioned(
              top: edge + safe.top,
              left: edge,
              right: edge,
              child: _Veil(bars: bars, away: -1.4, child: head),
            ),
            if (side != null && ScreenRoom.of(context).wide) ...[
              _arrow(edge, left: true, onTap: () => side(-1)),
              _arrow(edge, left: false, onTap: () => side(1)),
            ],
            Positioned(
              bottom: edge + safe.bottom,
              left: edge,
              right: edge,
              child: _Veil(bars: bars, away: 1.4, child: foot),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AnimatedOpacity(
                opacity: bars.shown ? 0 : 1,
                duration: _fade,
                child: Align(
                  alignment: Alignment.centerLeft,
                  widthFactor: 1,
                  child: FractionallySizedBox(
                    key: const Key('reader-line'),
                    widthFactor: share.clamp(0, 1),
                    child: SizedBox(
                      height: _line,
                      child: ColoredBox(
                        color: ShadTheme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _arrow(
    double edge, {
    required bool left,
    required VoidCallback onTap,
  }) => Positioned(
    left: left ? edge : null,
    right: left ? null : edge,
    top: 0,
    bottom: 0,
    child: Center(
      child: _Veil(
        bars: bars,
        away: 0,
        child: GlassSurface(
          radius: BorderRadius.circular(28),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: ReaderButton(
              key: Key(left ? 'side-left' : 'side-right'),
              icon: left ? AppIcons.left : AppIcons.right,
              label: left ? 'Ke kiri' : 'Ke kanan',
              onTap: onTap,
            ),
          ),
        ),
      ),
    ),
  );
}

class _Veil extends StatelessWidget {
  const _Veil({required this.bars, required this.away, required this.child});

  final QuietBars bars;
  final double away;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !bars.shown,
    child: ExcludeFocus(
      excluding: !bars.shown,
      child: MouseRegion(
        onEnter: (_) => bars.hold(on: true),
        onExit: (_) => bars.hold(on: false),
        child: AnimatedOpacity(
          opacity: bars.shown ? 1 : 0,
          duration: _fade,
          child: AnimatedSlide(
            offset: Offset(0, bars.shown ? 0 : away),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : _slide,
            curve: Motion.out,
            child: child,
          ),
        ),
      ),
    ),
  );
}
