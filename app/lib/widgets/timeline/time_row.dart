import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/screen_room.dart';
import 'sticky_label.dart';
import 'time_label.dart';
import 'time_shape.dart';

const _labelWidth = 148.0;
const _labelGap = 28.0;
const _wideEdge = 24.0;

typedef TimePlace = ({TimeShape shape, int among, double width});
typedef TimeCardBuilder = Widget Function(int index, TimePlace place);

class TimeRow extends StatefulWidget {
  const TimeRow({
    super.key,
    required this.title,
    required this.note,
    required this.count,
    required this.card,
    this.first = false,
    this.folds = false,
    this.sticksOnPhone = true,
  });

  final String title;
  final String note;
  final int count;
  final TimeCardBuilder card;
  final bool first;
  final bool folds;
  final bool sticksOnPhone;

  @override
  State<TimeRow> createState() => _TimeRowState();
}

class _TimeRowState extends State<TimeRow> with AutomaticKeepAliveClientMixin {
  bool _open = false;

  @override
  bool get wantKeepAlive => _open;

  void _toggle() {
    setState(() => _open = !_open);
    updateKeepAlive();
  }

  double _edge(ScreenRoom room) {
    if (room.wide) return _wideEdge;
    return widget.sticksOnPhone ? 0 : double.negativeInfinity;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final room = ScreenRoom.of(context);
    final shape = TimeShape.of(room, MediaQuery.sizeOf(context).width);
    final count = widget.count;
    final foldable = widget.folds && count > shape.folded;
    final label = TimeLabel(
      title: widget.title,
      note: widget.note,
      more: foldable ? (open: _open, count: count, onTap: _toggle) : null,
    );
    final top = shape.topRoom(count, first: widget.first);
    final bottom = shape.bottomRoom(count);
    final labelRoom =
        TimeLabel.phoneHeight(MediaQuery.textScalerOf(context)) +
        shape.labelGap(count);
    return Stack(
      children: [
        if (!widget.first)
          Positioned(
            left: room.left,
            right: room.right,
            top: 0,
            child: SizedBox(
              height: 1,
              child: ColoredBox(
                color: ShadTheme.of(context).colorScheme.border,
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.only(
            left: room.wide ? room.left + _labelWidth + _labelGap : room.left,
            right: room.right,
            top: room.wide ? top : top + labelRoom,
            bottom: bottom,
          ),
          child: _cards(shape, foldable && !_open ? shape.folded : count),
        ),
        Positioned(
          left: room.wide ? room.left : 0,
          right: room.wide ? null : 0,
          width: room.wide ? _labelWidth : null,
          top: 0,
          bottom: 0,
          child: StickyLabel(
            rest: top,
            below: bottom,
            edge: _edge(room),
            label: label,
          ),
        ),
      ],
    );
  }

  Widget _cards(TimeShape shape, int among) {
    final columns = shape.columnsFor(among);
    return LayoutBuilder(
      builder: (context, box) {
        final width =
            (box.maxWidth - shape.acrossGap * (columns - 1)) / columns;
        final place = (shape: shape, among: among, width: width);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: shape.downGap,
          children: [
            for (var start = 0; start < among; start += columns)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: shape.acrossGap,
                children: [
                  for (
                    var index = start;
                    index < among && index < start + columns;
                    index++
                  )
                    SizedBox(width: width, child: widget.card(index, place)),
                ],
              ),
          ],
        );
      },
    );
  }
}
