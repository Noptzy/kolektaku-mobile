import 'dart:math' as math;

const catLoopMillis = 1100;
const _bite = 0.52;
const _landing = 0.88;
const _hopHeight = 0.13;
const _deepest = 0.16;
const _tilt = 0.12;

typedef CatPose = ({double lift, double wide, double tall, double tilt});
typedef SnackPose = ({double travel, double size});

double _bump(double t, double from, double to) {
  if (t <= from || t >= to) return 0;
  return math.sin((t - from) / (to - from) * math.pi);
}

CatPose catPoseAt(double t) {
  final crouch = _bump(t, _bite - 0.14, _bite + 0.04);
  final hop = _bump(t, _bite, _landing);
  final land = _bump(t, _landing - 0.02, 1);
  final flat = (crouch + land * 0.7) * _deepest;
  return (
    lift: hop * _hopHeight,
    wide: 1 + flat - hop * 0.05,
    tall: 1 - flat + hop * 0.08,
    tilt: hop * _tilt,
  );
}

SnackPose snackPoseAt(double t) {
  if (t >= _bite) return (travel: 1, size: 0);
  final along = t / _bite;
  final eased = along * along;
  final near = ((along - 0.75) / 0.25).clamp(0.0, 1.0);
  return (travel: eased, size: math.min(1, along * 5) * (1 - near * 0.6));
}
