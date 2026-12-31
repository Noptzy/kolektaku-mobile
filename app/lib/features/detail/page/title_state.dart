import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/screen_room.dart';
import '../../../widgets/screen_header.dart';
import '../../../widgets/wide_frame.dart';

class TitleState extends StatelessWidget {
  const TitleState({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: ShadTheme.of(context).colorScheme.background,
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: ScreenRoom.of(context).wide ? railRoom : 0,
        ),
        child: Column(
          children: [
            const ScreenHeader(title: ''),
            Expanded(child: child),
          ],
        ),
      ),
    ),
  );
}
