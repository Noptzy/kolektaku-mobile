import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/detail/gallery/gallery_logic.dart';
import 'package:kolektaku/features/detail/gallery/picture_viewer.dart';
import 'package:kolektaku/platform/picture_saver.dart';
import 'package:kolektaku/widgets/touch_feel.dart';

import '../../support/screen_harness.dart';

const _wide = Size(1440, 900);
const _back = Key('picture-back');
const _next = Key('picture-next');

Finder _button(Key key) =>
    find.descendant(of: find.byKey(key), matching: find.byType(TouchFeel));

final _pictures = <GalleryPicture>[
  for (var number = 1; number <= 3; number++)
    (
      group: PictureGroup.wide,
      name: 'Latar',
      url: 'https://img.test/$number.jpg',
      fullUrl: 'https://img.test/$number-full.jpg',
    ),
];

class _Saver implements PictureSaver {
  final List<(String, String)> asked = [];
  bool works = true;

  @override
  Future<bool> save(String url, {required String name}) async {
    asked.add((url, name));
    return works;
  }
}

Future<void> _open(
  WidgetTester tester, {
  Size size = _wide,
  _Saver? saver,
}) async {
  await ScreenHarness().pump(
    tester,
    Builder(
      builder: (context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () =>
            openPictures(context, title: 'Kimi no Na wa.', pictures: _pictures),
        child: const SizedBox.expand(key: Key('opener')),
      ),
    ),
    size: size,
    extra: [pictureSaverProvider.overrideWithValue(saver ?? _Saver())],
  );
  await tester.tap(find.byKey(const Key('opener')));
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var frame = 0; frame < 40; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

String _place(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('picture-place'))).data!;

void main() {
  testWidgets('the picture on screen is saved in its sharpest size', (
    tester,
  ) async {
    final saver = _Saver();
    await _open(tester, saver: saver);
    await tester.tap(_button(_next));
    await _settle(tester);
    final save = find.byKey(const Key('picture-save'));
    final close = find.byKey(const Key('overlay-close'));
    expect(tester.getCenter(save).dx, lessThan(tester.getCenter(close).dx));
    await tester.tap(save);
    await _settle(tester);
    expect(saver.asked, [
      ('https://img.test/2-full.jpg', 'Kimi no Na wa. - Latar 2'),
    ]);
    expect(find.textContaining('Tersimpan'), findsOneWidget);
    expect(_place(tester), 'Latar · 2 dari 3');
    await tester.pump(const Duration(seconds: 6));
    await _settle(tester);
  });

  testWidgets('a picture that cannot be saved says so', (tester) async {
    await _open(tester, saver: _Saver()..works = false);
    await tester.tap(find.byKey(const Key('picture-save')));
    await _settle(tester);
    expect(find.textContaining('belum bisa disimpan'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await _settle(tester);
  });

  testWidgets('the buttons walk through the pictures and stop at the ends', (
    tester,
  ) async {
    await _open(tester);
    expect(_place(tester), 'Latar · 1 dari 3');
    await tester.tap(_button(_back));
    await _settle(tester);
    expect(_place(tester), 'Latar · 1 dari 3');
    for (final place in [2, 3, 3]) {
      await tester.tap(_button(_next));
      await _settle(tester);
      expect(_place(tester), 'Latar · $place dari 3');
    }
    await tester.tap(_button(_back));
    await _settle(tester);
    expect(_place(tester), 'Latar · 2 dari 3');
  });

  testWidgets('the arrow keys turn too', (tester) async {
    await _open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await _settle(tester);
    expect(_place(tester), 'Latar · 2 dari 3');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await _settle(tester);
    expect(_place(tester), 'Latar · 1 dari 3');
  });

  testWidgets('a phone swipes and has no buttons', (tester) async {
    await _open(tester, size: const Size(390, 844));
    expect(find.byKey(_next), findsNothing);
    await tester.fling(
      find.byKey(const Key('picture-pages')),
      const Offset(-300, 0),
      1200,
    );
    await _settle(tester);
    expect(_place(tester), 'Latar · 2 dari 3');
  });
}
