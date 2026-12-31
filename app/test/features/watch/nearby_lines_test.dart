import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/settings_providers.dart';
import 'package:kolektaku/features/watch/player/nearby_lines.dart';
import 'package:kolektaku/features/watch/player/subtitle_cues.dart';
import 'package:kolektaku/features/watch/player/translation_logic.dart';
import 'package:kolektaku/src/rust/dto/cues.dart';
import 'package:kolektaku/src/rust/dto/stream_extras.dart';

import 'player_extras_support.dart';

const _track = SubtitleDto(
  label: 'English',
  language: 'en',
  variant: 'full',
  url: 'https://subs.test/English.vtt',
  isDefault: false,
);

List<CueDto> _film(int count) => [
  for (var i = 0; i < count; i++) cue(i * 1000, i * 1000 + 900, 'line $i'),
];

List<CueDto> _spoken(List<CueDto> lines) => [
  for (final line in lines)
    CueDto(startMs: line.startMs, endMs: line.endMs, text: 'id ${line.text}'),
];

void main() {
  test('a short file is translated in one go', () {
    expect(nearbyLines(_film(200), Duration.zero), isNull);
  });

  test('the nearby part starts at the line that is spoken now', () {
    final lines = _film(600);
    expect(nearbyLines(lines, Duration.zero), (from: 0, to: nearbyCount));
    expect(nearbyLines(lines, const Duration(seconds: 300)), (
      from: 300,
      to: 300 + nearbyCount,
    ));
    expect(nearbyLines(lines, const Duration(hours: 2)), (
      from: 600 - nearbyCount,
      to: 600,
    ));
  });

  test('lines around the current moment are shown before the rest', () async {
    final lines = _film(600);
    final rest = Completer<CuePlanDto>();
    final asked = <int>[];
    final cues = SubtitleCues(
      settings: defaultSettings,
      position: () => const Duration(seconds: 300),
      loader: (request) async {
        if (!request.translate) return plan(lines);
        asked.add(request.lines!.length);
        if (request.lines!.length < lines.length) {
          return plan(_spoken(request.lines!), translated: true);
        }
        return rest.future;
      },
    );
    final loading = cues.load(_track, const []);
    await pumpEventQueue();
    expect(asked, [nearbyCount, 600]);
    expect(cues.status.value, TranslationStatus.translated);
    expect(cues.cues.value, hasLength(600));
    expect(cues.cues.value[299].text, 'line 299');
    expect(cues.cues.value[300].text, 'id line 300');
    expect(cues.cues.value[500].text, 'line 500');
    rest.complete(plan(_spoken(lines), translated: true));
    await loading;
    expect(cues.cues.value[500].text, 'id line 500');
    cues.dispose();
  });
}
