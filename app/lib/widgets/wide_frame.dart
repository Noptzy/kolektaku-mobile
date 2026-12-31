import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/destinations.dart';
import '../core/theme/glass_tokens.dart';
import '../core/theme/kolektaku_theme.dart';
import '../core/theme/screen_room.dart';
import 'side_rail.dart';

const railRoom = DockMetrics.railLeft + DockMetrics.railWidth;

int homeBranchOf(RouteMatchList matches) {
  for (final match in matches.matches) {
    if (match is! ShellRouteMatch) continue;
    final place = match.matches.first.matchedLocation;
    final index = appDestinations.indexWhere((one) => one.path == place);
    if (index >= 0) return index;
  }
  return 0;
}

class FrameControl {
  final ValueNotifier<double?> hue = ValueNotifier(null);
  final ValueNotifier<bool> railHidden = ValueNotifier(false);
  final ValueNotifier<bool> filled = ValueNotifier(false);

  void dispose() {
    hue.dispose();
    railHidden.dispose();
    filled.dispose();
  }
}

class FrameScope extends InheritedWidget {
  const FrameScope({super.key, required this.control, required super.child});

  final FrameControl control;

  static FrameControl? of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<FrameScope>()?.control;

  @override
  bool updateShouldNotify(FrameScope old) => old.control != control;
}

class WideFrame extends StatefulWidget {
  const WideFrame({super.key, required this.child, this.bleeds = false});

  final Widget child;
  final bool bleeds;

  @override
  State<WideFrame> createState() => _WideFrameState();
}

class _WideFrameState extends State<WideFrame> {
  final FrameControl _control = FrameControl();
  int? _origin;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _origin ??= homeBranchOf(
      GoRouter.of(context).routerDelegate.currentConfiguration,
    );
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = ScreenRoom.of(context).wide;
    return Stack(
      children: [
        if (wide && !widget.bleeds)
          ValueListenableBuilder(
            valueListenable: _control.hue,
            builder: (context, hue, _) => Positioned.fill(
              child: TitleTones(hue: hue, child: const _Ground()),
            ),
          ),
        ValueListenableBuilder(
          valueListenable: _control.filled,
          builder: (context, filled, child) => Positioned.fill(
            key: const Key('frame-content'),
            left: wide && !widget.bleeds && !filled ? railRoom : 0,
            child: child!,
          ),
          child: FrameScope(control: _control, child: widget.child),
        ),
        if (wide)
          ListenableBuilder(
            listenable: Listenable.merge([
              _control.hue,
              _control.railHidden,
              _control.filled,
            ]),
            builder: (context, child) =>
                _control.railHidden.value || _control.filled.value
                ? const SizedBox.shrink()
                : RailPlace(
                    child: TitleTones(
                      hue: _control.hue.value,
                      child: SideRail(
                        destinations: appDestinations,
                        currentIndex: _origin ?? 0,
                        onSelected: (index) =>
                            context.go(appDestinations[index].path),
                      ),
                    ),
                  ),
          ),
      ],
    );
  }
}

class _Ground extends StatelessWidget {
  const _Ground();

  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: ShadTheme.of(context).colorScheme.background);
}
