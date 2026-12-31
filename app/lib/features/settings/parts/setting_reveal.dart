import 'package:flutter/widgets.dart';

import '../../../core/theme/kolektaku_tokens.dart';

const _time = Duration(milliseconds: 280);

class SettingReveal extends StatefulWidget {
  const SettingReveal({super.key, required this.shown, required this.child});

  final bool shown;
  final Widget child;

  @override
  State<SettingReveal> createState() => _SettingRevealState();
}

class _SettingRevealState extends State<SettingReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _open = AnimationController(
    vsync: this,
    duration: _time,
    value: widget.shown ? 1 : 0,
  );
  late final CurvedAnimation _eased = CurvedAnimation(
    parent: _open,
    curve: Motion.out,
    reverseCurve: Motion.out.flipped,
  );

  @override
  void didUpdateWidget(SettingReveal old) {
    super.didUpdateWidget(old);
    if (old.shown == widget.shown) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _open.value = widget.shown ? 1 : 0;
    } else {
      widget.shown ? _open.forward() : _open.reverse();
    }
  }

  @override
  void dispose() {
    _eased.dispose();
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _open,
    builder: (context, child) =>
        _open.isDismissed ? const SizedBox.shrink() : child!,
    child: SizeTransition(
      sizeFactor: _eased,
      alignment: Alignment.topCenter,
      child: FadeTransition(opacity: _open, child: widget.child),
    ),
  );
}
