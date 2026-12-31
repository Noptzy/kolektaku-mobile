import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../setting_id.dart';
import 'setting_spot.dart';

const _glowTime = Duration(milliseconds: 1800);
const _settledAt = 0.3;
const _glowFade = Interval(0.45, 1, curve: Curves.easeOut);

class SettingPlate extends StatefulWidget {
  const SettingPlate({
    super.key,
    required this.id,
    required this.lit,
    required this.child,
  });

  final SettingId? id;
  final bool lit;
  final Widget child;

  @override
  State<SettingPlate> createState() => _SettingPlateState();
}

class _SettingPlateState extends State<SettingPlate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: _glowTime,
    animationBehavior: AnimationBehavior.preserve,
    value: 1,
  )..addListener(_follow);
  int? _answered;
  double? _restedAt;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final signal = SettingSpot.of(context);
    if (signal == null || signal.id != widget.id) return;
    if (signal.turn == _answered) return;
    _answered = signal.turn;
    WidgetsBinding.instance.addPostFrameCallback((_) => _answer());
  }

  Future<void> _center() async {
    await Scrollable.ensureVisible(
      context,
      alignment: 0.5,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : Motion.regular,
      curve: Motion.out,
    );
    if (mounted) _restedAt = Scrollable.maybeOf(context)?.position.pixels;
  }

  void _answer() {
    if (!mounted) return;
    _restedAt = null;
    _center();
    _glow.forward(from: 0);
  }

  void _follow() {
    final rested = _restedAt;
    if (rested == null || _glow.value < _settledAt) return;
    _restedAt = null;
    if (Scrollable.maybeOf(context)?.position.pixels != rested) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _center().then((_) => _restedAt = null);
    });
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final resting = widget.lit ? scheme.secondary : scheme.card;
    return AnimatedBuilder(
      animation: _glow,
      builder: (context, child) => AnimatedContainer(
        duration: _glow.isAnimating ? Duration.zero : Motion.regular,
        decoration: BoxDecoration(
          color: Color.lerp(
            scheme.primaryContainer,
            resting,
            _glowFade.transform(_glow.value),
          ),
          borderRadius: BorderRadius.circular(Radii.joint),
        ),
        child: child,
      ),
      child: widget.child,
    );
  }
}
