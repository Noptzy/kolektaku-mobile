import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/settings_providers.dart';
import 'package:kolektaku/features/settings/settings_edit.dart';
import 'package:kolektaku/features/watch/player/subtitle_cues.dart';
import 'package:kolektaku/src/rust/dto/cues.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';
import 'package:kolektaku/src/rust/dto/stream_extras.dart';

CueDto cue(int second) => CueDto(
  startMs: BigInt.from(second * 1000),
  endMs: BigInt.from(second * 1000 + 900),
  text: 'Baris $second',
);

SubtitleDto track(String url) => SubtitleDto(
  label: 'English',
  language: 'en',
  variant: 'full',
  url: url,
  isDefault: true,
);

void main() {
  testWidgets('torrent subtitles keep filling in while the file arrives', (
    tester,
  ) async {
    var calls = 0;
    final cues = SubtitleCues(
      loader: (request) async {
        calls++;
        return CuePlanDto(
          cues: [
            for (var second = 0; second < calls * 2; second++) cue(second),
          ],
          translated: false,
          failed: false,
        );
      },
      settings: defaultSettings.copyWith(
        translation: TranslationLanguageDto.off,
      ),
      position: () => Duration.zero,
    );
    await cues.load(track('torrent://0'), const []);
    expect(cues.cues.value, hasLength(2));
    await tester.pump(growingEvery);
    await tester.pump();
    expect(cues.cues.value, hasLength(4));
    cues.clear();
    await tester.pump(growingEvery);
    expect(calls, 2);
    cues.dispose();
  });

  testWidgets('ordinary subtitles are loaded once', (tester) async {
    var calls = 0;
    final cues = SubtitleCues(
      loader: (request) async {
        calls++;
        return CuePlanDto(cues: [cue(1)], translated: false, failed: false);
      },
      settings: defaultSettings.copyWith(
        translation: TranslationLanguageDto.off,
      ),
      position: () => Duration.zero,
    );
    await cues.load(track('https://subs.test/en.vtt'), const []);
    await tester.pump(growingEvery * 2);
    expect(calls, 1);
    cues.dispose();
  });
}
