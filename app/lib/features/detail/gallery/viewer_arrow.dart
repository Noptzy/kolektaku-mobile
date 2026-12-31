import 'package:flutter/widgets.dart';

import '../../../widgets/touch_feel.dart';

const viewerArrowSize = 56.0;
const _white = Color(0xFFFFFFFF);
const _rest = 0.14;
const _lit = 0.26;
const _asleep = 0.3;

class ViewerArrow extends StatelessWidget {
  const ViewerArrow({
    super.key,
    required this.side,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final Alignment side;
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Align(
    alignment: side,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: () {},
      child: _face(),
    ),
  );

  Widget _face() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Opacity(
      opacity: onTap == null ? _asleep : 1,
      child: TouchFeel(
        onTap: onTap,
        label: label,
        builder: (context, {required pressed, required hovered}) =>
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: viewerArrowSize,
              height: viewerArrowSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _white.withValues(
                  alpha: pressed || hovered ? _lit : _rest,
                ),
              ),
              child: Icon(icon, size: 28, color: _white),
            ),
      ),
    ),
  );
}
