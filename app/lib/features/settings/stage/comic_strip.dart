import 'package:flutter/widgets.dart';

import 'stage_frame.dart';

const comicAsset = 'assets/preview/comic.jpg';
const comicAspect = 0.7075;
const _pages = [0, 1, 2, 3, 0];
const _sheetPages = 4;
const _time = Duration(milliseconds: 9600);
const _flick = Cubic(0.3, 0, 0.1, 1);
const _swipe = Cubic(0.32, 0.72, 0, 1);
const _scrolling = <StageStep>[
  (0, 0.09, 0),
  (0.21, 0.34, 1),
  (0.46, 0.59, 2),
  (0.71, 0.84, 3),
  (0.96, 1, 4),
];
const _swiping = <StageStep>[
  (0, 0.12, 0),
  (0.19, 0.37, 1),
  (0.44, 0.62, 2),
  (0.69, 0.87, 3),
  (0.94, 1, 4),
];

class ComicSheet extends StatelessWidget {
  const ComicSheet({super.key, required this.page, required this.tall});

  final int page;
  final double tall;

  @override
  Widget build(BuildContext context) {
    final wide = tall * comicAspect;
    return ClipRect(
      child: SizedBox(
        width: wide,
        height: tall,
        child: OverflowBox(
          alignment: Alignment(-1 + page * 2 / (_sheetPages - 1), 0),
          minWidth: wide * _sheetPages,
          maxWidth: wide * _sheetPages,
          minHeight: tall,
          maxHeight: tall,
          child: Image.asset(
            comicAsset,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
    );
  }
}

class ComicStrip extends StatelessWidget {
  const ComicStrip({
    super.key,
    required this.tall,
    required this.scrolls,
    required this.leftward,
  });

  final double tall;
  final bool scrolls;
  final bool leftward;

  Offset _placeOf(int index, double at) {
    final wide = tall * comicAspect;
    final gone = scrolls
        ? stagedValue(at, _scrolling, _flick)
        : stagedValue(at, _swiping, _swipe);
    if (scrolls) return Offset(0, (index - gone) * tall);
    return Offset((index - gone) * wide * (leftward ? -1 : 1), 0);
  }

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(10),
      boxShadow: const [
        BoxShadow(
          color: Color(0x80000000),
          blurRadius: 24,
          offset: Offset(0, 10),
        ),
      ],
    ),
    child: Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: tall * comicAspect,
            height: tall,
            child: StageLoop(
              time: _time,
              restartOn: (scrolls, leftward),
              builder: (context, at) => Stack(
                children: [
                  for (final (index, page) in _pages.indexed)
                    Transform.translate(
                      offset: _placeOf(index, at),
                      child: ComicSheet(page: page, tall: tall),
                    ),
                ],
              ),
            ),
          ),
        ),
        _Finger(scrolls: scrolls, leftward: leftward),
      ],
    ),
  );
}

class _Finger extends StatelessWidget {
  const _Finger({required this.scrolls, required this.leftward});

  final bool scrolls;
  final bool leftward;

  @override
  Widget build(BuildContext context) => StageLoop(
    time: _time ~/ 4,
    restartOn: (scrolls, leftward),
    builder: (context, at) {
      final from = scrolls ? 0.34 : 0.42;
      final reach = scrolls ? 46.0 : 38.0;
      final curve = scrolls ? _flick : _swipe;
      final gone = curve.transform(((at - from) / 0.34).clamp(0, 1));
      final travel = reach * (1 - 2 * gone);
      final shown =
          ((at - from + 0.14) / 0.14).clamp(0.0, 1.0) *
          (1 - ((at - from - 0.34) / 0.16).clamp(0.0, 1.0));
      return Transform.translate(
        offset: scrolls
            ? Offset(0, travel)
            : Offset(travel * (leftward ? -1 : 1), 0),
        child: Opacity(
          opacity: shown,
          child: Transform.scale(
            scale: 1.25 - 0.25 * shown,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x47000000),
                border: Border.all(color: const Color(0xE6FFFFFF), width: 2),
              ),
            ),
          ),
        ),
      );
    },
  );
}
