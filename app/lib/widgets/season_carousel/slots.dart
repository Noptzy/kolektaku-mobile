import 'dart:math';

const slideGap = 8.0;
const _edge = 2;

typedef SlideSizes = ({double target, double medium, double small});
typedef Slot = ({double left, double size});

class SlidePlan {
  const SlidePlan({
    required this.width,
    required this.large,
    required this.thin,
    required this.pitch,
    required this.turn,
    required this.steps,
    required this.shapes,
  });

  final double width;
  final double large;
  final double thin;
  final double pitch;
  final int turn;
  final int steps;
  final List<List<double>> shapes;
}

SlidePlan? planSlides(double width, int count, SlideSizes sizes) {
  final (:target, :medium, :small) = sizes;
  if (count * (target + slideGap) <= width + slideGap) return null;
  final fit = max(
    1,
    ((width + slideGap) / (target + slideGap) - medium - small + 0.5).floor(),
  );
  final many = min(fit, count - _edge);
  if (many < 1) return null;
  final large = (width - slideGap * (many + 1)) / (many + medium + small);
  final wide = List.filled(many, large);
  final mid = large * medium;
  final thin = large * small;
  final turn = count - many - _edge;
  return SlidePlan(
    width: width,
    large: large,
    thin: thin,
    pitch: large + slideGap,
    turn: turn,
    steps: turn + _edge,
    shapes: [
      [...wide, mid, thin],
      [mid, ...wide, thin],
      [thin, mid, ...wide],
    ],
  );
}

double _mix(double from, double to, double share) => from + (to - from) * share;

List<Slot> _lay(List<double> sizes) {
  var left = 0.0;
  return [
    for (final size in sizes)
      (left: (left += size + slideGap) - size - slideGap, size: size),
  ];
}

Slot? slotOf(SlidePlan plan, int index, double at) {
  final now = at.clamp(0.0, plan.steps.toDouble());
  if (now > plan.turn) {
    final phase = now - plan.turn;
    final from = min(_edge - 1, phase.floor());
    final sizes = [
      for (final (place, size) in plan.shapes[from].indexed)
        _mix(size, plan.shapes[from + 1][place], phase - from),
    ];
    final place = index - plan.turn;
    return place < 0 || place >= sizes.length ? null : _lay(sizes)[place];
  }
  final slots = <Slot>[
    (left: -slideGap, size: 0),
    ..._lay(plan.shapes.first),
    (left: plan.width + slideGap, size: 0),
  ];
  final place = index - now + 1;
  if (place.floor() < 0 || place.ceil() >= slots.length) return null;
  final before = slots[place.floor()];
  final after = slots[place.ceil()];
  final share = place - place.floor();
  return (
    left: _mix(before.left, after.left, share),
    size: _mix(before.size, after.size, share),
  );
}
