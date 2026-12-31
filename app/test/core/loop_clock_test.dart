import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/loop_clock.dart';

const _lap = Duration(milliseconds: 1600);

class _Follower extends StatefulWidget {
  const _Follower({required this.clock, this.wanted = true});

  final LoopClock clock;
  final bool wanted;

  @override
  State<_Follower> createState() => _FollowerState();
}

class _FollowerState extends State<_Follower> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.clock.follow(context, wanted: widget.wanted);
  }

  @override
  void didUpdateWidget(_Follower old) {
    super.didUpdateWidget(old);
    widget.clock.follow(context, wanted: widget.wanted);
  }

  @override
  void dispose() {
    widget.clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}

Future<void> _show(
  WidgetTester tester,
  LoopClock clock, {
  bool wanted = true,
  bool visible = true,
  bool still = false,
}) => tester.pumpWidget(
  MediaQuery(
    data: MediaQueryData(disableAnimations: still),
    child: TickerMode(
      enabled: visible,
      child: _Follower(clock: clock, wanted: wanted),
    ),
  ),
);

void main() {
  testWidgets('it redraws at half the screen speed while it runs', (
    tester,
  ) async {
    final clock = LoopClock(_lap);
    var draws = 0;
    clock.addListener(() => draws++);
    await _show(tester, clock);
    expect(clock.running, isTrue);
    for (var step = 0; step < 50; step++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(clock.value, closeTo(0.5, 0.02));
    expect(draws, 25);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('it rests when not wanted, hidden, or motion is reduced', (
    tester,
  ) async {
    final clock = LoopClock(_lap);
    await _show(tester, clock);
    await _show(tester, clock, wanted: false);
    expect(clock.running, isFalse);
    await _show(tester, clock);
    expect(clock.running, isTrue);
    await _show(tester, clock, visible: false);
    expect(clock.running, isFalse);
    await _show(tester, clock, still: true);
    expect(clock.running, isFalse);
    final rested = clock.value;
    await tester.pump(const Duration(seconds: 1));
    expect(clock.value, rested);
  });

  testWidgets('a swaying clock goes there and back', (tester) async {
    final clock = LoopClock(const Duration(milliseconds: 160), sways: true);
    await _show(tester, clock);
    await tester.pump(const Duration(milliseconds: 16 * 8));
    expect(clock.value, closeTo(0.8, 0.01));
    await tester.pump(const Duration(milliseconds: 16 * 6));
    expect(clock.value, closeTo(0.6, 0.01));
  });
}
