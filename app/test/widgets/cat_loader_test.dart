import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/widgets/cat_loader.dart';
import 'package:kolektaku/widgets/cat_loader_motion.dart';

import 'widget_harness.dart';

void main() {
  test('the loop starts and ends in the same pose', () {
    final first = catPoseAt(0);
    final last = catPoseAt(1);
    expect(last.lift, closeTo(first.lift, 0.001));
    expect(last.tall, closeTo(first.tall, 0.001));
  });

  test('the cat jumps after the snack has arrived', () {
    expect(snackPoseAt(0).travel, 0);
    expect(snackPoseAt(0.4).size, greaterThan(0));
    expect(snackPoseAt(0.6).size, 0);
    expect(catPoseAt(0.2).lift, 0);
    expect(catPoseAt(0.7).lift, greaterThan(0.1));
    expect(catPoseAt(0.7).tall, greaterThan(1));
    expect(catPoseAt(0.47).tall, lessThan(1));
  });

  testWidgets('it moves on its own and is read out as loading', (tester) async {
    await pumpAtSize(
      tester,
      const Center(child: CatLoader()),
      size: const Size(390, 300),
    );
    expect(tester.hasRunningAnimations, isTrue);
    expect(find.bySemanticsLabel('Memuat'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
