import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/widgets/status_shade.dart';

import 'widget_harness.dart';

Future<void> _show(WidgetTester tester, {double top = 40}) => pumpAtSize(
  tester,
  Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(padding: EdgeInsets.only(top: top)),
      child: StatusShade(
        child: ListView(children: const [SizedBox(height: 3000)]),
      ),
    ),
  ),
);

double _strength(WidgetTester tester) => tester
    .widget<Opacity>(
      find.ancestor(
        of: find.byKey(const Key('status-shade')),
        matching: find.byType(Opacity),
      ),
    )
    .opacity;

void main() {
  testWidgets('the clock gets a backing once the page has moved', (
    tester,
  ) async {
    await _show(tester);
    expect(_strength(tester), 0);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(_strength(tester), 1);
    await tester.drag(find.byType(ListView), const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(_strength(tester), 0);
  });

  testWidgets('a window without a status bar has no backing', (tester) async {
    await _show(tester, top: 0);
    expect(find.byKey(const Key('status-shade')), findsNothing);
  });
}
