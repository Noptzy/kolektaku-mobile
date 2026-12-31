import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../widgets/touch_feel.dart';
import '../player/engine_view.dart';
import '../player/player_button.dart';
import '../player/stream_spinner.dart';
import '../watch_controller.dart';

const _black = Color(0xFF000000);
const _radius = 20.0;
const _buttonSize = 40.0;
const _spinnerSize = 32.0;
const _barHeight = 3.0;

class MiniPlayerCard extends StatelessWidget {
  const MiniPlayerCard({
    super.key,
    required this.controller,
    required this.onOpen,
    required this.onClose,
  });

  final WatchController controller;
  final VoidCallback onOpen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final session = controller.session;
    return Semantics(
      container: true,
      label: 'Pemutar kecil, ${controller.request.title}',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _black,
          borderRadius: BorderRadius.circular(_radius),
          boxShadow: const [
            BoxShadow(
              color: Color(0x80000000),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_radius),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (session != null) EngineView(engine: session.engine),
              GestureDetector(
                key: const Key('mini-open'),
                behavior: HitTestBehavior.opaque,
                onTap: onOpen,
              ),
              if (session == null)
                IgnorePointer(child: Center(child: _waiting(scheme)))
              else
                ValueListenableBuilder(
                  valueListenable: session.engine.snapshot,
                  builder: (context, now, _) => Stack(
                    fit: StackFit.expand,
                    children: [
                      Center(
                        child: now.buffering
                            ? const StreamSpinner(size: _spinnerSize)
                            : _MiniButton(
                                key: const Key('mini-toggle'),
                                icon: now.playing
                                    ? AppIcons.pause
                                    : AppIcons.play,
                                label: now.playing ? 'Jeda' : 'Putar',
                                onTap: session.togglePlay,
                              ),
                      ),
                      Align(
                        alignment: Alignment.bottomLeft,
                        child: FractionallySizedBox(
                          widthFactor: now.fraction,
                          child: ColoredBox(
                            color: scheme.primary,
                            child: const SizedBox(
                              height: _barHeight,
                              width: double.infinity,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Positioned(
                right: 4,
                top: 4,
                child: _MiniButton(
                  key: const Key('mini-close'),
                  icon: AppIcons.close,
                  label: 'Tutup pemutar',
                  onTap: onClose,
                ),
              ),
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(_radius),
                    border: Border.all(color: scheme.border),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _waiting(ShadColorScheme scheme) => controller.error == null
      ? const StreamSpinner(size: _spinnerSize)
      : const Icon(LucideIcons.circleAlert, color: playerWhite);
}

class _MiniButton extends StatelessWidget {
  const _MiniButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TouchFeel(
    onTap: onTap,
    label: label,
    builder: (context, {required pressed, required hovered}) => Container(
      width: _buttonSize,
      height: _buttonSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _black.withValues(alpha: pressed || hovered ? 0.72 : 0.5),
      ),
      child: Icon(icon, size: 20, color: playerWhite),
    ),
  );
}
