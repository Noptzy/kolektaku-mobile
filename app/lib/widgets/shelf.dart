import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_text.dart';
import '../core/theme/kolektaku_tokens.dart';
import '../core/theme/screen_room.dart';
import 'row_arrows.dart';
import 'see_all_button.dart';

const shelfHeadHeight = 40.0;
const _toolGap = 6.0;

class ShelfHead extends StatelessWidget {
  const ShelfHead({super.key, required this.title, this.tools = const []});

  final String title;
  final List<Widget> tools;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: shelfHeadHeight),
      child: Row(
        spacing: _toolGap,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: theme.textTheme.shelfTitle.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
          ...tools,
        ],
      ),
    );
  }
}

class Shelf extends StatefulWidget {
  const Shelf({
    super.key,
    required this.title,
    required this.height,
    required this.itemCount,
    required this.itemBuilder,
    this.onAll,
    this.gap,
    this.sides,
    this.tools = const [],
  });

  final String title;
  final double height;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final VoidCallback? onAll;
  final double? gap;
  final EdgeInsets? sides;
  final List<Widget> tools;

  @override
  State<Shelf> createState() => _ShelfState();
}

class _ShelfState extends State<Shelf> {
  final ScrollController _row = ScrollController();
  RowReach _reach = const RowReach();

  @override
  void dispose() {
    _row.dispose();
    super.dispose();
  }

  bool _heard(Notification notice) {
    final metrics = rowMetricsOf(notice);
    if (metrics == null || metrics.axis != Axis.horizontal) return false;
    final reach = RowReach.of(metrics);
    if (reach != _reach && mounted) setState(() => _reach = reach);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final room = ScreenRoom.of(context);
    final sides = widget.sides ?? room.sides;
    final onAll = widget.onAll;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: sides,
          child: ShelfHead(
            title: widget.title,
            tools: [
              if (room.wide && _reach.needed)
                RowArrows(title: widget.title, reach: _reach, controller: _row),
              ...widget.tools,
              if (onAll != null)
                SeeAllButton(title: widget.title, onTap: onAll),
            ],
          ),
        ),
        const SizedBox(height: Spacing.md),
        SizedBox(
          height: widget.height,
          child: NotificationListener<Notification>(
            onNotification: _heard,
            child: ListView.separated(
              controller: _row,
              scrollDirection: Axis.horizontal,
              padding: sides,
              itemCount: widget.itemCount,
              separatorBuilder: (_, _) =>
                  SizedBox(width: widget.gap ?? room.cardGap),
              itemBuilder: widget.itemBuilder,
            ),
          ),
        ),
      ],
    );
  }
}
