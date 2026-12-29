import 'package:flutter/widgets.dart';

import '../../core/title_kind.dart';
import '../../widgets/segment_switch.dart';

const _segmentWidth = 76.0;

class Top10Switch extends StatelessWidget {
  const Top10Switch({
    super.key,
    required this.kinds,
    required this.selected,
    required this.onChanged,
    this.stretched = false,
  });

  final List<TitleKind> kinds;
  final TitleKind selected;
  final ValueChanged<TitleKind> onChanged;
  final bool stretched;

  @override
  Widget build(BuildContext context) => SegmentSwitch(
    options: [
      for (final kind in kinds)
        (
          key: Key('top10-switch-${kind.name}'),
          value: kind,
          label: titleKindLabel(kind),
        ),
    ],
    selected: selected,
    onChanged: onChanged,
    segmentWidth: stretched ? null : _segmentWidth,
  );
}
