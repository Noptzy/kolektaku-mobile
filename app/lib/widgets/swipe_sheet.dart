import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/screen_room.dart';

const sheetDismissDistance = 96.0;
const sheetDismissVelocity = 700.0;
const _widest = 560.0;
const _settleDuration = Duration(milliseconds: 180);

bool shouldDismiss({required double distance, required double velocity}) =>
    distance >= sheetDismissDistance || velocity >= sheetDismissVelocity;

Future<T?> showSwipeSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final theme = ShadTheme.of(context, listen: false);
  return showShadSheet<T>(
    context: context,
    side: ShadSheetSide.bottom,
    useRootNavigator: true,
    builder: (sheetContext) => ShadTheme(
      data: theme,
      child: SwipeDismiss(
        child: _SheetRoom(child: Builder(builder: builder)),
      ),
    ),
  );
}

class _SheetRoom extends StatelessWidget {
  const _SheetRoom({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ScreenRoom.of(context).wide
      ? Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _widest),
            child: child,
          ),
        )
      : child;
}

class SwipeDismiss extends StatefulWidget {
  const SwipeDismiss({super.key, required this.child});

  final Widget child;

  @override
  State<SwipeDismiss> createState() => _SwipeDismissState();
}

class _SwipeDismissState extends State<SwipeDismiss>
    with SingleTickerProviderStateMixin {
  late final AnimationController _settle = AnimationController(
    vsync: this,
    duration: _settleDuration,
  );
  double _offset = 0;

  @override
  void initState() {
    super.initState();
    _settle.addStatusListener((status) {
      if (status == AnimationStatus.completed) setState(() => _offset = 0);
    });
  }

  @override
  void dispose() {
    _settle.dispose();
    super.dispose();
  }

  void _drag(DragUpdateDetails details) {
    _settle.stop();
    setState(() => _offset = (_offset + details.delta.dy).clamp(0, 4000));
  }

  void _release(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (shouldDismiss(distance: _offset, velocity: velocity)) {
      Navigator.of(context).maybePop();
      return;
    }
    _settle.forward(from: 0);
  }

  double get _shift => _settle.isAnimating
      ? _offset * (1 - Curves.easeOut.transform(_settle.value))
      : _offset;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const Key('swipe-dismiss'),
      onVerticalDragUpdate: _drag,
      onVerticalDragEnd: _release,
      child: AnimatedBuilder(
        animation: _settle,
        builder: (context, child) =>
            Transform.translate(offset: Offset(0, _shift), child: child),
        child: widget.child,
      ),
    );
  }
}
