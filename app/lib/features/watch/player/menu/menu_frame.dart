import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/glass_tokens.dart';
import '../../../../core/theme/kolektaku_text.dart';
import '../../../../core/theme/screen_room.dart';
import '../../../../widgets/glass_surface.dart';
import '../../../../widgets/touch_feel.dart';

const menuWidth = 280.0;
const menuHeight = 320.0;
const _overVideo = 0.4;
const _phoneShare = 0.6;

class PlayerMenuFrame extends StatelessWidget {
  const PlayerMenuFrame({
    super.key,
    required this.title,
    required this.child,
    this.onBack,
  });

  final String title;
  final Widget child;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final wide = ScreenRoom.of(context).wide;
    final screen = MediaQuery.sizeOf(context);
    final low = screen.width > screen.height;
    final shape = wide
        ? BorderRadius.circular(24)
        : low
        ? BorderRadius.circular(28)
        : const BorderRadius.vertical(top: Radius.circular(28));
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: wide ? menuWidth : double.infinity,
        maxHeight: wide ? menuHeight : screen.height * _phoneShare,
      ),
      child: GlassSurface(
        key: const Key('player-menu'),
        radius: shape,
        fill: wide || low ? _overVideo : Glass.fill,
        child: _body(context, wide: wide),
      ),
    );
  }

  Widget _body(BuildContext context, {required bool wide}) => Padding(
    padding: wide
        ? const EdgeInsets.all(8)
        : EdgeInsets.fromLTRB(
            12,
            16,
            12,
            16 + MediaQuery.paddingOf(context).bottom,
          ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _head(context, wide: wide),
        Flexible(child: SingleChildScrollView(child: child)),
      ],
    ),
  );

  Widget _head(BuildContext context, {required bool wide}) {
    final color = ShadTheme.of(context).colorScheme.foreground;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 8, 12, wide ? 8 : 12),
      child: Row(
        spacing: 8,
        children: [
          if (onBack case final back?)
            TouchFeel(
              key: const Key('player-menu-back'),
              onTap: back,
              label: 'Kembali',
              builder: (context, {required pressed, required hovered}) =>
                  Icon(AppIcons.back, size: 24, color: color),
            ),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: wide
                  ? words(16, 24, weight: 600, color: color)
                  : words(22, 28, color: color),
            ),
          ),
        ],
      ),
    );
  }
}
