import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_color_scheme.dart';
import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../widgets/touch_feel.dart';
import '../settings/parts/setting_frame.dart';
import 'reader_zoom.dart';

const _height = 48.0;
const _side = 48.0;
const _middle = 64.0;
const _asleep = 0.38;

class ReaderSizeRow extends StatelessWidget {
  const ReaderSizeRow({super.key, required this.zoom, required this.asleep});

  final ReaderZoom zoom;
  final bool asleep;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return SettingFrame(
      id: null,
      title: 'Ukuran halaman',
      asleep: asleep,
      control: ListenableBuilder(
        listenable: zoom,
        builder: (context, _) => DecoratedBox(
          decoration: BoxDecoration(
            color: ShadTheme.of(context).colorScheme.highest,
            borderRadius: Radii.chipShape,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _step(context, screen, -1),
              _now(context, screen),
              _step(context, screen, 1),
            ],
          ),
        ),
      ),
    );
  }

  Widget _step(BuildContext context, Size screen, int by) {
    final can = zoom.canStep(by);
    return Opacity(
      opacity: can ? 1 : _asleep,
      child: TouchFeel(
        key: Key(by > 0 ? 'size-up' : 'size-down'),
        label: by > 0 ? 'Perbesar halaman' : 'Perkecil halaman',
        onTap: can ? () => zoom.step(by, screen) : null,
        builder: (context, {required pressed, required hovered}) => SizedBox(
          width: _side,
          height: _height,
          child: Icon(
            by > 0 ? LucideIcons.plus : LucideIcons.minus,
            size: 20,
            color: ShadTheme.of(context).colorScheme.foreground,
          ),
        ),
      ),
    );
  }

  Widget _now(BuildContext context, Size screen) => TouchFeel(
    key: const Key('size-reset'),
    label: 'Kembalikan ukuran halaman',
    onTap: () => zoom.step(0, screen),
    builder: (context, {required pressed, required hovered}) => SizedBox(
      width: _middle,
      height: _height,
      child: Center(
        child: Text(
          '${(zoom.zoom * 100).round()}%',
          style: words(
            14,
            20,
            weight: 500,
            even: true,
            color: ShadTheme.of(context).colorScheme.foreground,
          ),
        ),
      ),
    ),
  );
}
