import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers/settings_providers.dart';
import '../../../src/rust/dto/settings.dart';
import 'home_stage_row.dart';
import 'stage_frame.dart';

const _rollTime = Duration(seconds: 15);
const _shuffleTime = Duration(milliseconds: 560);
const _swap = Cubic(0.77, 0, 0.175, 1);
const _roll = <StageStep>[(0, 0.3, 0), (0.42, 0.66, 1), (0.78, 1, 0)];
const _rows = [
  (HomeFocusDto.anime, 'Anime sedang ramai'),
  (HomeFocusDto.film, 'Film sedang ramai'),
  (HomeFocusDto.manga, 'Komik paling populer'),
  (HomeFocusDto.novel, 'Novel sedang ramai'),
];

List<HomeFocusDto> homeRowOrder(HomeFocusDto first) => [
  first,
  for (final (own, _) in _rows)
    if (own != first) own,
];

class HomeStage extends ConsumerWidget {
  const HomeStage({super.key, required this.roomy});

  final bool roomy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final focus = ref.watch(
      currentSettingsProvider.select((now) => now.homeFocus),
    );
    final order = homeRowOrder(focus);
    final still = MediaQuery.disableAnimationsOf(context);
    return StageFrame(
      label: 'Contoh Beranda',
      child: LayoutBuilder(
        builder: (context, box) {
          final side = roomy ? 24.0 : 16.0;
          final gap = roomy ? 12.0 : 8.0;
          final poster = roomy ? (box.maxWidth - side * 2 - gap * 6) / 7 : 78.0;
          final line = poster * 1.5 + (roomy ? 68 : 50);
          return Stack(
            fit: StackFit.expand,
            children: [
              _Roll(
                focus: focus,
                line: line,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (final (own, name) in _rows)
                      AnimatedPositioned(
                        key: ValueKey(own),
                        left: side,
                        right: 0,
                        top: line * order.indexOf(own),
                        height: line,
                        duration: still ? Duration.zero : _shuffleTime,
                        curve: _swap,
                        child: HomeStageRow(
                          focus: own,
                          name: name,
                          poster: poster,
                          gap: gap,
                          side: side,
                          roomy: roomy,
                        ),
                      ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: roomy ? 16 : 10,
                child: Center(child: MiniDock(roomy: roomy)),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Roll extends StatelessWidget {
  const _Roll({required this.focus, required this.line, required this.child});

  final HomeFocusDto focus;
  final double line;
  final Widget child;

  @override
  Widget build(BuildContext context) => StageLoop(
    time: _rollTime,
    restartOn: focus,
    builder: (context, at) => Transform.translate(
      offset: Offset(0, -line * stagedValue(at, _roll, _swap)),
      child: child,
    ),
  );
}
