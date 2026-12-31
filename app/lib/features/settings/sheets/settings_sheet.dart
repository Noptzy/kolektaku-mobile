import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../core/theme/screen_room.dart';
import '../../../widgets/glass_surface.dart';
import '../../../widgets/swipe_sheet.dart';

const _time = Duration(milliseconds: 320);
const _curve = Cubic(0.32, 0.72, 0, 1);
const _rise = 32.0;
const _fill = 0.9;
const _narrow = 440.0;
const _roomyWidth = 600.0;
const _besideWidth = 400.0;
const _besideTop = 88.0;
const _veil = Color(0x80000000);
const _lightVeil = Color(0x14000000);

Future<T?> showSettingsSheet<T>({
  required BuildContext context,
  required String title,
  required WidgetBuilder builder,
  Widget? action,
  bool roomy = false,
  bool beside = false,
}) {
  final theme = ShadTheme.of(context, listen: false);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup',
    barrierColor: beside ? _lightVeil : _veil,
    transitionDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : _time,
    transitionBuilder: (context, motion, _, child) => AnimatedBuilder(
      animation: motion,
      builder: (context, child) => Opacity(
        opacity: (motion.value * 1.6).clamp(0, 1),
        child: Transform.translate(
          offset: Offset(0, _rise * (1 - _curve.transform(motion.value))),
          child: child,
        ),
      ),
      child: child,
    ),
    pageBuilder: (context, _, _) => ShadTheme(
      data: theme,
      child: _Frame(
        title: title,
        action: action,
        width: beside
            ? _besideWidth
            : roomy
            ? _roomyWidth
            : _narrow,
        beside: beside,
        child: Builder(builder: builder),
      ),
    ),
  );
}

class _Frame extends StatelessWidget {
  const _Frame({
    required this.title,
    required this.action,
    required this.width,
    required this.beside,
    required this.child,
  });

  final String title;
  final Widget? action;
  final double width;
  final bool beside;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final wide = ScreenRoom.of(context).wide;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final body = _body(context, wide);
    if (wide) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          beside ? _besideTop : 16,
          16,
          16 + keyboard,
        ),
        child: Align(
          alignment: beside ? Alignment.topRight : Alignment.center,
          child: SizedBox(
            width: width,
            child: GlassSurface(
              radius: BorderRadius.circular(Radii.sheet),
              fill: _fill,
              child: body,
            ),
          ),
        ),
      );
    }
    return Align(
      alignment: Alignment.bottomCenter,
      child: SwipeDismiss(
        child: GlassSurface(
          radius: const BorderRadius.vertical(
            top: Radius.circular(Radii.sheet),
          ),
          fill: _fill,
          child: Padding(
            padding: EdgeInsets.only(bottom: keyboard),
            child: body,
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, bool wide) {
    final size = MediaQuery.sizeOf(context);
    final bottom = wide ? 0.0 : MediaQuery.paddingOf(context).bottom;
    final scheme = ShadTheme.of(context).colorScheme;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      namesRoute: true,
      label: title,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: (size.height - keyboard) * 0.86),
        child: Padding(
          padding: EdgeInsets.fromLTRB(12, wide ? 20 : 12, 12, 20 + bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Spacing.lg,
            children: [
              if (!wide)
                Center(
                  child: Container(
                    width: 32,
                    height: 4,
                    decoration: BoxDecoration(
                      color: scheme.outline,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: words(
                          22,
                          28,
                          weight: 550,
                          spacing: 0,
                          color: scheme.foreground,
                        ),
                      ),
                    ),
                    ?action,
                  ],
                ),
              ),
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }
}
