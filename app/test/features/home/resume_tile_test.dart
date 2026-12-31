import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/theme/app_icons.dart';
import 'package:kolektaku/features/films/film_cards.dart';
import 'package:kolektaku/features/films/film_progress.dart';
import 'package:kolektaku/features/home/resume_tile.dart';
import 'package:kolektaku/src/rust/dto/art.dart';
import 'package:kolektaku/src/rust/dto/film_detail.dart';
import 'package:kolektaku/src/rust/dto/films.dart';
import 'package:kolektaku/src/rust/dto/library.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/widgets/cover_image.dart';

import '../../support/fake_film_gateway.dart';
import '../../support/screen_harness.dart';
import '../../support/screen_shots.dart';
import '../collection/collection_support.dart';

const _wide = 'https://img.test/wide.jpg';

ProgressDto _item({
  MediaKindDto kind = MediaKindDto.anime,
  String title = 'Hotaru no Yomeiri',
  double position = 750,
  double length = 1450,
}) {
  final base = progress(1, kind: kind, unit: 4, title: title);
  return ProgressDto(
    reference: base.reference,
    kind: kind,
    unitNumber: 4,
    title: title,
    coverUrl: 'https://img.test/cover.jpg',
    position: position,
    length: length,
    updatedAtSecs: base.updatedAtSecs,
    completed: false,
  );
}

ProgressDto _film(FilmRefDto reference, {int season = 0, int episode = 0}) =>
    filmAsProgress(
      FilmProgressDto(
        target: FilmTargetDto(
          reference: reference,
          season: season,
          episode: episode,
        ),
        title: 'Judul film',
        positionSecs: 60,
        lengthSecs: 6900,
        finished: false,
        updatedAtSecs: BigInt.one,
      ),
    );

Future<ScreenHarness> _show(
  WidgetTester tester,
  ProgressDto item, {
  VoidCallback? onTap,
  void Function(ScreenHarness harness)? prepare,
}) async {
  final harness = ScreenHarness();
  prepare?.call(harness);
  await harness.pump(
    tester,
    Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: 256,
        child: ResumeTile(progress: item, onTap: onTap ?? () {}),
      ),
    ),
  );
  await tester.pump();
  return harness;
}

String? _picture(WidgetTester tester) =>
    tester.widget<CoverImage>(find.byType(CoverImage)).url;

void main() {
  setUpAll(loadDesignFonts);

  testWidgets('shows the title, the episode, and the time left', (
    tester,
  ) async {
    await _show(tester, _item());
    expect(find.text('Hotaru no Yomeiri'), findsOneWidget);
    expect(find.text('Episode 4 · sisa 12 mnt'), findsOneWidget);
    expect(find.byIcon(AppIcons.play), findsOneWidget);
    final done = tester.getSize(find.byKey(const Key('resume-done')));
    expect(done.width, closeTo((256 - 24) * 750 / 1450, 0.5));
    expect(done.height, 4);
  });

  testWidgets('a comic and a novel show a book and their own position', (
    tester,
  ) async {
    await _show(
      tester,
      _item(kind: MediaKindDto.manga, position: 7, length: 24),
    );
    expect(find.text('Chapter 4 · hal. 7/24'), findsOneWidget);
    expect(find.byIcon(AppIcons.book), findsOneWidget);
    await _show(
      tester,
      _item(kind: MediaKindDto.novel, position: 40, length: 120),
    );
    expect(find.text('Chapter 4 · 33% dibaca'), findsOneWidget);
  });

  testWidgets('a series names its season and a movie only its time', (
    tester,
  ) async {
    await _show(tester, _film(breakingBad, season: 2, episode: 3));
    expect(
      find.text('Musim 2 · Episode 3 · sisa 1 jam 54 mnt'),
      findsOneWidget,
    );
    await _show(tester, _film(dune));
    expect(find.text('sisa 1 jam 54 mnt'), findsOneWidget);
  });

  testWidgets('the picture is wide when there is one, else the cover', (
    tester,
  ) async {
    await _show(
      tester,
      _item(),
      prepare: (harness) =>
          harness.art.anime[1] = const TitleArtDto(wides: [_wide], posters: []),
    );
    expect(_picture(tester), _wide);
    await _show(tester, _item());
    expect(_picture(tester), 'https://img.test/cover.jpg');
  });

  testWidgets('a movie finds its wide picture under its own reference', (
    tester,
  ) async {
    await _show(
      tester,
      _film(dune),
      prepare: (harness) => harness.art.films[dune] = const TitleArtDto(
        wides: [_wide],
        posters: [],
      ),
    );
    expect(filmRefOf(_film(dune).reference), dune);
    expect(_picture(tester), _wide);
  });

  testWidgets('tapping anywhere on the card continues', (tester) async {
    var taps = 0;
    await _show(tester, _item(), onTap: () => taps++);
    await tester.tap(find.text('Hotaru no Yomeiri'));
    await tester.tap(find.byIcon(AppIcons.play));
    expect(taps, 2);
  });

  testWidgets('is announced as one button with the whole story', (
    tester,
  ) async {
    await _show(tester, _item());
    final label = tester.getSemantics(find.byType(ResumeTile)).label;
    expect(label, 'Lanjutkan Hotaru no Yomeiri, Episode 4 · sisa 12 mnt');
  });

  testWidgets('a long title and large text stay inside the given height', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    const long =
        'Tensei shitara Slime Datta Ken Gaiden: Tempest no Kyoudai to Sekai '
        'no Hate de Hajimaru Mono Gatari';
    await _show(tester, _item(title: long));
    final height = tester.getSize(find.byType(ResumeTile)).height;
    final scaler = tester.platformDispatcher.textScaleFactor;
    expect(
      height,
      closeTo(resumeTileHeight(256, TextScaler.linear(scaler)), 1),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('no progress at all still reads cleanly', (tester) async {
    await _show(tester, _item(position: 0, length: 0));
    expect(find.text('Episode 4'), findsOneWidget);
    expect(tester.getSize(find.byKey(const Key('resume-done'))).width, 0);
  });
}
