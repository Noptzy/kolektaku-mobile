import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/app_icons.dart';
import '../core/theme/kolektaku_text.dart';
import 'touch_feel.dart';

const _ground = Color(0xEB000000);
const _ink = Color(0xFFFFFFFF);

Future<void> showFullOverlay(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  Widget? action,
}) {
  final theme = ShadTheme.of(context, listen: false);
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (context, _, _) => ShadTheme(
        data: theme,
        child: _FullOverlay(
          title: title,
          action: action,
          child: Builder(builder: builder),
        ),
      ),
      transitionsBuilder: (context, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

class _FullOverlay extends StatelessWidget {
  const _FullOverlay({required this.title, required this.child, this.action});

  final String title;
  final Widget? action;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    void close() => Navigator.of(context).pop();
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): close},
      child: Focus(
        autofocus: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: close,
          child: ColoredBox(
            color: _ground,
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: words(
                              16,
                              24,
                              weight: 500,
                              spacing: 0.15,
                              color: _ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ?action,
                        TouchFeel(
                          key: const Key('overlay-close'),
                          onTap: close,
                          label: 'Tutup',
                          builder:
                              (context, {required pressed, required hovered}) =>
                                  const SizedBox.square(
                                    dimension: 48,
                                    child: Icon(
                                      AppIcons.close,
                                      size: 24,
                                      color: _ink,
                                    ),
                                  ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(child: child),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
