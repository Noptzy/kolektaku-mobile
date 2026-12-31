import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/settings_providers.dart';
import 'package:kolektaku/features/settings/settings_edit.dart';
import 'package:kolektaku/features/watch/player/spare_subtitles.dart';
import 'package:kolektaku/features/watch/player/subtitle_offer.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';
import 'package:kolektaku/src/rust/dto/stream_extras.dart';

import 'player_logic_support.dart';

class _Turn {
  final SubtitleOffer offer = SubtitleOffer(
    defaultSettings.copyWith(subtitleLanguage: SubtitleLanguageDto.indonesian),
  );
  int changes = 0;
  late final SpareTurn turn = SpareTurn(offer, onChanged: () => changes++);

  List<String> get labels => [for (final one in offer.tracks.value) one.label];
}

void main() {
  test('a spare language fills the gap the video itself leaves', () {
    final rig = _Turn();
    rig.offer.useLive([sub('Español', 'es')]);
    rig.offer.useSpare([sub('Cadangan', 'id'), sub('Otro', 'es')]);
    expect(rig.labels, ['Español', 'Cadangan']);
    expect(rig.offer.wanted?.label, 'Cadangan');
  });

  test('a language the video brings itself wins over the spare one', () {
    final rig = _Turn();
    rig.offer.useSpare([sub('Cadangan', 'id')]);
    rig.offer.useLive([sub('Indonesia', 'id')]);
    expect(rig.labels, ['Indonesia']);
  });

  testWidgets('the spare list waits for the video to tell its own', (
    tester,
  ) async {
    final rig = _Turn();
    unawaited(rig.turn.start(() async => [sub('Cadangan', 'id')]));
    await tester.pump(const Duration(seconds: 1));
    expect(rig.labels, isEmpty);
    rig.turn.hearLive([sub('Español', 'es')]);
    await tester.pump();
    expect(rig.labels, ['Español', 'Cadangan']);
  });

  testWidgets('a silent video gets the spare list after a short wait', (
    tester,
  ) async {
    final rig = _Turn();
    unawaited(rig.turn.start(() async => [sub('Cadangan', 'id')]));
    await tester.pump(spareWait);
    await tester.pump();
    expect(rig.labels, ['Cadangan']);
    expect(rig.changes, 1);
  });

  testWidgets('an answer for an earlier video is ignored', (tester) async {
    final rig = _Turn();
    final late = Completer<List<SubtitleDto>>();
    unawaited(rig.turn.start(() => late.future));
    rig.turn.stop();
    late.complete([sub('Lama', 'id')]);
    await tester.pump(spareWait);
    expect(rig.labels, isEmpty);
  });

  testWidgets('a failing spare list changes nothing', (tester) async {
    final rig = _Turn();
    unawaited(rig.turn.start(() async => throw StateError('mati')));
    await tester.pump(spareWait);
    expect(rig.labels, isEmpty);
    expect(rig.changes, 0);
  });
}
