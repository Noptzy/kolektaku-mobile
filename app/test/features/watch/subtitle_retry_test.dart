import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/settings_providers.dart';
import 'package:kolektaku/features/watch/player/player_session.dart';
import 'package:kolektaku/features/watch/player/slow_sign.dart';
import 'package:kolektaku/features/watch/player/subtitle_coverage.dart';
import 'package:kolektaku/features/watch/player/subtitle_retry.dart';
import 'package:kolektaku/features/watch/player/translation_logic.dart';
import 'package:kolektaku/src/rust/dto/cues.dart';

import 'fake_engine.dart';
import 'player_extras_support.dart';

const _id = 'https://subs.test/Indonesian.vtt';
const _en = 'https://subs.test/English.vtt';

class _Flaky {
  _Flaky(this.failures, {this.translationFailures = 0});

  final Map<String, int> failures;
  int translationFailures;
  final List<String> asked = [];

  late final PlayerSession session = PlayerSession(
    engine: FakeEngine(),
    stream: hlsStream(),
    refetch: () async => hlsStream(),
    settings: defaultSettings,
    cueLoader: (request) async {
      if (request.translate) {
        if (translationFailures-- > 0) throw StateError('offline');
        return plan([cue(0, 1000, 'terjemahan')], translated: true);
      }
      asked.add(request.url);
      final left = failures[request.url] ?? 0;
      failures[request.url] = left - 1;
      if (left > 0) throw StateError('offline');
      return plan([cue(0, 1000, request.url)]);
    },
  );

  List<String> get shown => [
    for (final CueDto line in session.extras.cues.value) line.text,
  ];
}

Future<_Flaky> _play(WidgetTester tester, _Flaky flaky) async {
  await flaky.session.start(Duration.zero);
  await tester.pump();
  return flaky;
}

void main() {
  testWidgets('a subtitle that fails is asked again until it comes', (
    tester,
  ) async {
    final flaky = await _play(tester, _Flaky({_id: 2}));
    final extras = flaky.session.extras;
    expect(flaky.shown, isEmpty);
    expect(extras.subtitleCues.waiting.value, isTrue);
    await tester.pump(fetchWait(0));
    await tester.pump(fetchWait(1));
    await tester.pump();
    expect(flaky.shown, [_id]);
    expect(extras.subtitleCues.waiting.value, isFalse);
    await tester.pump(const Duration(minutes: 1));
    expect(flaky.asked, [_id, _id, _id]);
    await flaky.session.close();
  });

  testWidgets('a subtitle that keeps failing gives way to English', (
    tester,
  ) async {
    final flaky = await _play(tester, _Flaky({_id: 99}));
    await tester.pump(fetchWait(0));
    await tester.pump(fetchWait(1));
    await tester.pump();
    final extras = flaky.session.extras;
    expect(extras.subtitle.value?.language, 'en');
    expect(flaky.shown, ['terjemahan']);
    expect(extras.subtitleCues.notice.value, missingSubtitleNotice);
    await flaky.session.close();
  });

  testWidgets('the Indonesian one takes over again once it comes', (
    tester,
  ) async {
    final flaky = await _play(tester, _Flaky({_id: 4}));
    await tester.pump(fetchWait(0));
    await tester.pump(fetchWait(1));
    await tester.pump();
    final extras = flaky.session.extras;
    expect(extras.subtitle.value?.language, 'en');
    await tester.pump(returnWait(0)!);
    await tester.pump();
    expect(extras.subtitle.value?.language, 'en');
    await tester.pump(returnWait(1)!);
    await tester.pump();
    expect(extras.subtitle.value?.language, 'id');
    expect(flaky.shown, [_id]);
    expect(extras.subtitleCues.notice.value, isNull);
    await flaky.session.close();
  });

  testWidgets('a subtitle picked by hand is never replaced', (tester) async {
    final flaky = await _play(tester, _Flaky({_id: 3}));
    await tester.pump(fetchWait(0));
    await tester.pump(fetchWait(1));
    await tester.pump();
    final extras = flaky.session.extras;
    await extras.pickSubtitle(extras.subtitle.value);
    await tester.pump(const Duration(minutes: 3));
    await tester.pump();
    expect(extras.subtitle.value?.language, 'en');
    await flaky.session.close();
  });

  testWidgets('a subtitle that has no stand-in says so once', (tester) async {
    final flaky = await _play(tester, _Flaky({_en: 99}));
    final extras = flaky.session.extras;
    unawaited(
      extras.pickSubtitle(
        extras.available.firstWhere((track) => track.url == _en),
      ),
    );
    await tester.pump();
    await tester.pump(fetchWait(0));
    await tester.pump(fetchWait(1));
    await tester.pump();
    expect(extras.subtitleCues.notice.value, stuckSubtitleNotice);
    expect(extras.subtitleCues.slow.value, isFalse);
    await flaky.session.close();
  });

  testWidgets('a slow subtitle is announced until it comes', (tester) async {
    final flaky = await _play(tester, _Flaky({_id: 2}));
    final slow = flaky.session.extras.subtitleCues.slow;
    expect(slow.value, isFalse);
    await tester.pump(slowAfter);
    expect(slow.value, isTrue);
    await tester.pump(fetchWait(1));
    await tester.pump();
    expect(flaky.shown, [_id]);
    expect(slow.value, isFalse);
    await flaky.session.close();
  });

  testWidgets('offline the Indonesian one is kept and still comes back', (
    tester,
  ) async {
    final flaky = await _play(tester, _Flaky({_id: 5, _en: 99}));
    await tester.pump(const Duration(seconds: 1));
    for (var second = 0; second < 40; second++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(flaky.session.extras.subtitle.value?.language, 'id');
    expect(flaky.shown, [_id]);
    await flaky.session.close();
  });

  testWidgets('picking a waiting subtitle asks for it at once', (tester) async {
    final flaky = await _play(tester, _Flaky({_id: 1}));
    final extras = flaky.session.extras;
    await extras.pickSubtitle(extras.subtitle.value);
    expect(flaky.shown, [_id]);
    await flaky.session.close();
  });

  testWidgets('a failed translation keeps the text and is tried again', (
    tester,
  ) async {
    final flaky = _Flaky({}, translationFailures: 1);
    await _play(tester, flaky);
    final extras = flaky.session.extras;
    await extras.selectSubtitle(extras.available.first);
    expect(flaky.shown, [_en]);
    expect(extras.subtitleCues.status.value, TranslationStatus.failed);
    await tester.pump(const Duration(seconds: 20));
    await tester.pump();
    expect(flaky.shown, ['terjemahan']);
    await flaky.session.close();
  });

  test('the pause follows the service within bounds', () {
    final now = DateTime.fromMillisecondsSinceEpoch(1000000);
    expect(translationWait(null, now).inSeconds, 20);
    expect(translationWait(BigInt.from(900), now).inSeconds, 20);
    expect(translationWait(BigInt.from(1060), now).inSeconds, 61);
    expect(translationWait(BigInt.from(99999), now).inMinutes, 10);
  });
}
