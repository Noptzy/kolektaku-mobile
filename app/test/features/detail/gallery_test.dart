import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/art_providers.dart';
import 'package:kolektaku/features/detail/gallery/gallery_logic.dart';
import 'package:kolektaku/features/detail/gallery/title_gallery.dart';
import 'package:kolektaku/src/rust/dto/art.dart';
import 'package:kolektaku/src/rust/dto/credits.dart';

import 'detail_opening.dart';
import 'detail_support.dart';

const _trailer = TrailerDto(site: 'youtube', videoId: 'abc123');

List<GalleryPicture> _pictures({
  String? cover = 'https://img.test/c.jpg',
  String? banner = 'https://img.test/b.jpg',
  TitleArtDto art = noArt,
  List<StillPicture> stills = const [],
  TrailerDto? trailer,
}) => galleryPictures(
  cover: cover,
  banner: banner,
  art: art,
  stills: stills,
  trailer: trailer,
);

Future<void> _openGallery(WidgetTester tester) async {
  await open(
    tester,
    view: catalogView(
      head: detail(banner: 'https://img.test/b.jpg', trailer: _trailer),
    ),
  );
  await scrollTo(tester, find.byKey(const Key('trailer-card')));
}

Future<void> _pickWide(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Latar'));
  await tester.pumpAndSettle();
  await tester.drag(find.byType(Scrollable).first, const Offset(0, 200));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Latar'));
  await tester.pumpAndSettle();
}

void main() {
  test('pictures are grouped and never repeat', () {
    final all = _pictures(
      banner: 'https://img.test/c.jpg',
      stills: [(name: 'Episode 1', url: 'https://img.test/1.jpg')],
      trailer: _trailer,
    );
    expect(all.map((one) => one.group), [
      PictureGroup.poster,
      PictureGroup.still,
      PictureGroup.frame,
      PictureGroup.frame,
      PictureGroup.frame,
    ]);
  });

  test('only safe addresses become pictures', () {
    expect(_pictures(cover: 'http://img.test/c.jpg', banner: null), isEmpty);
  });

  test('a long season is spread over at most twelve stills', () {
    final stills = spreadStills([
      for (var number = 1; number <= 30; number++)
        (name: 'Episode $number', url: 'https://img.test/$number.jpg'),
      (name: 'Kosong', url: null),
    ]);
    expect(stills.length, lessThanOrEqualTo(12));
    expect(stills.first.name, 'Episode 1');
    expect(stills[1].name, 'Episode 4');
  });

  test('tiny stills step aside when enough sharp ones exist', () {
    StillPicture tiny(int number) => (
      name: 'Kecil $number',
      url: 'https://img.test/banners/episodes/$number.jpg',
    );
    StillPicture sharp(int number) =>
        (name: 'Tajam $number', url: 'https://img.test/$number.jpg');
    final many = spreadStills([
      for (var i = 0; i < 5; i++) ...[tiny(i), sharp(i)],
    ]);
    expect(many.map((one) => one.name), everyElement(startsWith('Tajam')));
    final few = spreadStills([tiny(1), tiny(2), sharp(1)]);
    expect(few, hasLength(3));
  });

  test('one lonely picture is no gallery, a trailer always is', () {
    final one = _pictures(banner: null);
    expect(TitleGallery.worthShowing(one, null), isFalse);
    expect(TitleGallery.worthShowing(const [], _trailer), isTrue);
    expect(TitleGallery.worthShowing(_pictures(), null), isTrue);
  });

  test('the count names what is there', () {
    expect(galleryCount(1, 30), '1 trailer · 30 gambar');
    expect(galleryCount(0, 2), '2 gambar');
  });

  testWidgets('picking a group shows only that group', (tester) async {
    await _openGallery(tester);
    await _pickWide(tester);
    expect(find.byKey(const Key('trailer-card')), findsNothing);
    expect(find.text('1 gambar'), findsOneWidget);
  });

  for (final (name, close) in <(String, Future<void> Function(WidgetTester))>[
    (
      'the close button',
      (tester) => tester.tap(find.byKey(const Key('overlay-close'))),
    ),
    ('escape', (tester) => tester.sendKeyEvent(LogicalKeyboardKey.escape)),
    ('going back', (tester) async => tester.binding.handlePopRoute()),
  ]) {
    testWidgets('a picture opens large and $name leaves it', (tester) async {
      await _openGallery(tester);
      await _pickWide(tester);
      await tester.tap(find.byKey(const ValueKey('https://img.test/b.jpg')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('picture-pages')), findsOneWidget);
      await close(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('picture-pages')), findsNothing);
      expect(find.text('Kimi no Na wa.'), findsWidgets);
    });
  }
}
