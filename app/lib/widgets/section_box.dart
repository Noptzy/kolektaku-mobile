import 'package:flutter/widgets.dart';

import '../core/theme/kolektaku_tokens.dart';
import '../core/theme/screen_room.dart';
import 'shelf.dart';

class SectionBox extends StatelessWidget {
  const SectionBox({
    super.key,
    required this.title,
    required this.child,
    this.tools = const [],
    this.sides,
    this.bleeds = false,
  });

  final String title;
  final Widget child;
  final List<Widget> tools;
  final EdgeInsets? sides;
  final bool bleeds;

  @override
  Widget build(BuildContext context) {
    final around = sides ?? ScreenRoom.of(context).sides;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Spacing.md,
      children: [
        Padding(
          padding: around,
          child: ShelfHead(title: title, tools: tools),
        ),
        if (bleeds) child else Padding(padding: around, child: child),
      ],
    );
  }
}
