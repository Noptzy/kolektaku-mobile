import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/subtitle_style.dart';
import 'package:kolektaku/data/providers/settings_providers.dart';
import 'package:kolektaku/features/settings/setting_id.dart';
import 'package:kolektaku/features/settings/settings_edit.dart';
import 'package:kolektaku/features/settings/stage/watch_moment.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';

import 'settings_support.dart';

final _line = find.text(indonesianLines[1]);

TextStyle previewStyle(WidgetTester tester) =>
    DefaultTextStyle.of(tester.element(_line)).style;

double previewOpacity(WidgetTester tester) => tester
    .widget<AnimatedOpacity>(
      find.ancestor(of: _line, matching: find.byType(AnimatedOpacity)).first,
    )
    .opacity;

void main() {
  testWidgets('language and size are saved', (tester) async {
    final harness = await openPage(tester, 'subtitle');
    await choose(tester, SettingId.subtitle, 'Inggris');
    await choose(tester, SettingId.subtitleSize, 'Besar');
    final saved = harness.settings.saves.last;
    expect(saved.subtitleLanguage, SubtitleLanguageDto.english);
    expect(saved.subtitleSize, SubtitleSizeDto.large);
  });

  testWidgets('every size is offered, including a very large one', (
    tester,
  ) async {
    final harness = await openPage(tester, 'subtitle');
    await choose(tester, SettingId.subtitleSize, 'Sangat besar');
    expect(harness.settings.saves.single.subtitleSize, SubtitleSizeDto.huge);
  });

  testWidgets('the preview grows with the size', (tester) async {
    await openPage(tester, 'subtitle');
    final medium = previewStyle(tester).fontSize!;
    await choose(tester, SettingId.subtitleSize, 'Besar');
    expect(previewStyle(tester).fontSize, greaterThan(medium));
    await choose(tester, SettingId.subtitleSize, 'Kecil');
    expect(previewStyle(tester).fontSize, lessThan(medium));
  });

  testWidgets('the text colour is picked from swatches and shown live', (
    tester,
  ) async {
    final harness = await openPage(tester, 'subtitle');
    expect(previewStyle(tester).color, subtitleInk(SubtitleColorDto.white));
    await pickSwatch(tester, SettingId.subtitleInk, SubtitleColorDto.yellow);
    expect(previewStyle(tester).color, subtitleInk(SubtitleColorDto.yellow));
    expect(
      harness.settings.saves.single.subtitleColor,
      SubtitleColorDto.yellow,
    );
  });

  testWidgets('the edge is a dark outline until another style is chosen', (
    tester,
  ) async {
    final harness = await openPage(tester, 'subtitle');
    final outline = previewStyle(tester).shadows!;
    expect(outline.length, greaterThan(4));
    expect(
      outline.every((shadow) => shadow.color == const Color(0xFF000000)),
      isTrue,
    );
    await choose(tester, SettingId.subtitleEdge, 'Bayangan');
    expect(previewStyle(tester).shadows!.length, lessThan(outline.length));
    await choose(tester, SettingId.subtitleEdge, 'Tanpa');
    expect(previewStyle(tester).shadows ?? const [], isEmpty);
    expect(harness.settings.saves.last.subtitleEdge, SubtitleEdgeDto.none);
  });

  testWidgets('the background has a strength, and then a colour', (
    tester,
  ) async {
    final harness = await openPage(tester, 'subtitle');
    BoxDecoration box() =>
        tester
                .widget<AnimatedContainer>(
                  find
                      .ancestor(
                        of: _line,
                        matching: find.byType(AnimatedContainer),
                      )
                      .first,
                )
                .decoration!
            as BoxDecoration;
    expect(box().color, isNull);
    expect(settingRow(SettingId.subtitleBoxInk), findsNothing);
    await choose(tester, SettingId.subtitleBox, 'Sedang');
    await pickSwatch(
      tester,
      SettingId.subtitleBoxInk,
      SubtitleBoxColorDto.navy,
    );
    expect(box().color!.a, closeTo(0.7, 0.01));
    final saved = harness.settings.saves.last;
    expect(saved.subtitleBoxColor, SubtitleBoxColorDto.navy);
    expect(saved.subtitleBoxOpacity, SubtitleBoxOpacityDto.medium);
  });

  testWidgets('turning subtitles off hides the line and rests its looks', (
    tester,
  ) async {
    final harness = await openPage(tester, 'subtitle');
    expect(previewOpacity(tester), 1);
    await choose(tester, SettingId.subtitle, 'Mati');
    expect(previewOpacity(tester), 0);
    final saves = harness.settings.saves.length;
    await tester.tap(
      find.byKey(const Key('segment-Kecil')),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    expect(harness.settings.saves, hasLength(saves));
  });

  testWidgets('the default look comes back and that can be undone', (
    tester,
  ) async {
    final harness = await openPage(
      tester,
      'subtitle',
      stored: defaultSettings.copyWith(
        subtitleSize: SubtitleSizeDto.huge,
        subtitleColor: SubtitleColorDto.pink,
        subtitleEdge: SubtitleEdgeDto.none,
        subtitleBoxOpacity: SubtitleBoxOpacityDto.full,
      ),
    );
    await tester.tap(find.byKey(const Key('subtitle-reset')));
    await tester.pumpAndSettle();
    final saved = harness.settings.saves.last;
    expect(saved.subtitleSize, SubtitleSizeDto.medium);
    expect(saved.subtitleColor, SubtitleColorDto.white);
    expect(saved.subtitleEdge, SubtitleEdgeDto.outline);
    expect(saved.subtitleBoxOpacity, SubtitleBoxOpacityDto.off);
    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    final undone = harness.settings.saves.last;
    expect(undone.subtitleSize, SubtitleSizeDto.huge);
    expect(undone.subtitleColor, SubtitleColorDto.pink);
  });

  testWidgets('the preview stays on screen while the options scroll', (
    tester,
  ) async {
    await openPage(tester, 'subtitle', size: const Size(390, 844));
    final before = tester.getTopLeft(_line);
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(_line), before);
    expect(find.byKey(const Key('settings-back')), findsOneWidget);
  });

  test('sizes scale, the colours differ and the box strength grows', () {
    expect(subtitleScale(SubtitleSizeDto.small), lessThan(1));
    expect(subtitleScale(SubtitleSizeDto.huge), greaterThan(1.5));
    expect({
      for (final color in SubtitleColorDto.values) subtitleInk(color),
    }, hasLength(SubtitleColorDto.values.length));
    expect(subtitleBoxAlpha(SubtitleBoxOpacityDto.off), 0);
    expect(subtitleBoxAlpha(SubtitleBoxOpacityDto.full), 1);
    expect(subtitleBoxDecoration(defaultSettings), isNull);
    expect(
      subtitleBoxDecoration(
        defaultSettings.copyWith(
          subtitleBoxOpacity: SubtitleBoxOpacityDto.light,
        ),
      ),
      isNotNull,
    );
  });
}
