import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/widgets/swipe_sheet.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

const _title = 'Judul sheet';
const _tabPage = 'Halaman tab';
const _dockHeight = 160.0;
final _branchNavigator = GlobalKey<NavigatorState>();

class _TabPage extends StatelessWidget {
  const _TabPage();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text(_tabPage),
        ShadButton(
          key: const Key('open'),
          onPressed: () => showSwipeSheet<void>(
            context: context,
            builder: (sheetContext) => ShadSheet(
              title: const Text(_title),
              child: ShadButton(
                key: const Key('apply'),
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('Terapkan'),
              ),
            ),
          ),
          child: const Text('Buka'),
        ),
      ],
    );
  }
}

Widget _shellWithDock() {
  return ShadApp(
    home: Stack(
      children: [
        Positioned.fill(
          child: Navigator(
            key: _branchNavigator,
            onGenerateRoute: (settings) => PageRouteBuilder<void>(
              pageBuilder: (_, _, _) => const _TabPage(),
            ),
          ),
        ),
        const Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: _dockHeight,
          child: ColoredBox(key: Key('dock'), color: Color(0xFF000000)),
        ),
      ],
    ),
  );
}

Future<void> _openFromTab(WidgetTester tester) async {
  await tester.pumpWidget(_shellWithDock());
  await tester.tap(find.byKey(const Key('open')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a sheet opened from a tab lives above the tab navigator', (
    tester,
  ) async {
    await _openFromTab(tester);
    expect(find.text(_title), findsOneWidget);
    final insideBranch = find.descendant(
      of: find.byKey(_branchNavigator),
      matching: find.text(_title),
    );
    expect(insideBranch, findsNothing);
  });

  testWidgets('the dock does not cover the sheet buttons', (tester) async {
    await _openFromTab(tester);
    final apply = find.byKey(const Key('apply'));
    final hit = tester.hitTestOnBinding(tester.getCenter(apply));
    final hitApply = hit.path.any(
      (entry) =>
          entry.target == tester.renderObject(find.byKey(const Key('apply'))),
    );
    expect(hitApply, isTrue);
  });

  testWidgets('system back closes the sheet and keeps the tab page', (
    tester,
  ) async {
    await _openFromTab(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(_title), findsNothing);
    expect(find.text(_tabPage), findsOneWidget);
  });
}
