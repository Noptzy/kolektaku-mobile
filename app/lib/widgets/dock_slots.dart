const dockIconSize = 24.0;
const dockLabelGap = 8.0;
const _roomy = 36.0;
const _snug = 20.0;
const _startShare = 4 / 9;
const _leastTouch = 48.0;

typedef DockSlots = ({double active, double rest, double lead});

DockSlots dockSlots({
  required double room,
  required int count,
  required double label,
}) {
  final words = dockIconSize + dockLabelGap + label;
  final others = count - 1;
  final active = (room - others * _leastTouch).clamp(
    words + _snug,
    words + _roomy,
  );
  final rest = others == 0 ? 0.0 : (room - active) / others;
  return (active: active, rest: rest, lead: (active - words) * _startShare);
}

double dockIconCenter(DockSlots slots, int index, int selected) {
  if (index == selected) {
    return index * slots.rest + slots.lead + dockIconSize / 2;
  }
  final before = index > selected
      ? (index - 1) * slots.rest + slots.active
      : index * slots.rest;
  return before + slots.rest / 2;
}
