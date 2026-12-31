import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'comic_strip.dart';
import 'stage_frame.dart';

const _time = Duration(milliseconds: 6400);
const _depth = 1 / 1600;
const _turning = Cubic(0.77, 0, 0.175, 1);
const _firstTurn = <StageStep>[(0, 0.18, 0), (0.34, 1, 1)];
const _secondTurn = <StageStep>[(0, 0.68, 0), (0.84, 1, 1)];

class ComicPair extends StatelessWidget {
  const ComicPair({super.key, required this.tall, required this.leftward});

  final double tall;
  final bool leftward;

  double get _wide => tall * comicAspect;

  Widget _flat(int page, {required bool left}) => Positioned(
    left: left ? 0 : _wide,
    top: 0,
    child: _Bent(page: page, tall: tall, foldLeft: !left),
  );

  Widget _leaf(int front, int back, double turned) {
    final over = turned > 0.5;
    final way = leftward ? 1.0 : -1.0;
    final angle = math.pi * turned * way;
    final sheet = _Bent(
      page: over ? back : front,
      tall: tall,
      foldLeft: over == leftward,
    );
    return Positioned(
      left: leftward ? 0 : _wide,
      top: 0,
      child: Transform(
        alignment: leftward ? Alignment.centerRight : Alignment.centerLeft,
        transform: Matrix4.identity()
          ..setEntry(3, 2, _depth)
          ..rotateY(angle),
        child: over ? Transform.flip(flipX: true, child: sheet) : sheet,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: _wide * 2,
    height: tall,
    child: StageLoop(
      time: _time,
      restartOn: leftward,
      builder: (context, at) {
        final first = stagedValue(at, _firstTurn, _turning);
        final second = stagedValue(at, _secondTurn, _turning);
        final leaves = [_leaf(3, 0, second), _leaf(1, 2, first)];
        return Stack(
          clipBehavior: Clip.none,
          children: [
            _flat(0, left: !leftward),
            _flat(1, left: leftward),
            ...(second > 0 ? leaves.reversed : leaves),
          ],
        );
      },
    ),
  );
}

class _Bent extends StatelessWidget {
  const _Bent({required this.page, required this.tall, required this.foldLeft});

  final int page;
  final double tall;
  final bool foldLeft;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: foldLeft ? Alignment.centerLeft : Alignment.centerRight,
        end: foldLeft ? Alignment.centerRight : Alignment.centerLeft,
        stops: const [0, 0.1],
        colors: const [Color(0x66000000), Color(0x00000000)],
      ),
    ),
    child: ComicSheet(page: page, tall: tall),
  );
}
