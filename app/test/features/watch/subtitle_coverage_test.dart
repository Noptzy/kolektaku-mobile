import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/settings_providers.dart';
import 'package:kolektaku/features/watch/player/subtitle_coverage.dart';
import 'package:kolektaku/features/settings/settings_edit.dart';
import 'package:kolektaku/src/rust/dto/cues.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';

import 'player_extras_support.dart';

const _id = 'https://subs.test/Indonesian.vtt';
const _en = 'https://subs.test/English.vtt';
const _film = Duration(minutes: 90);

CueDto _at(int minute) => cue(minute * 60000, minute * 60000 + 2000, '$minute');

Rig _rig({required int idEnds, required int enEnds, SettingsDto? settings}) =>
    Rig(
      settings: settings,
      cues: {
        _id: [_at(1), _at(idEnds)],
        _en: [_at(1), _at(enEnds)],
      },
    );

Future<void> _play(Rig rig) async {
  rig.engine.length = _film;
  await rig.start();
  rig.engine.emit(position: const Duration(seconds: 1), playing: true);
  await pumpEventQueue();
}

void main() {
  test('a file is short only when much of a long video is left', () {
    expect(stopsEarly([_at(30)], _film), isTrue);
    expect(stopsEarly([_at(80)], _film), isFalse);
    expect(stopsEarly([_at(1)], const Duration(minutes: 5)), isFalse);
    expect(stopsEarly(const [], _film), isFalse);
  });

  test('a cut Indonesian file gives way to the English one', () async {
    final rig = _rig(idEnds: 30, enEnds: 83);
    await _play(rig);
    expect(rig.session.extras.subtitle.value?.language, 'en');
    expect(rig.translateAsks.single.url, _en);
    expect(
      rig.session.extras.subtitleCues.notice.value,
      incompleteSubtitleNotice,
    );
    await rig.session.close();
  });

  test('a whole Indonesian file stays', () async {
    final rig = _rig(idEnds: 82, enEnds: 83);
    await _play(rig);
    expect(rig.session.extras.subtitle.value?.language, 'id');
    expect(rig.asked, isNot(contains(_en)));
    await rig.session.close();
  });

  test('an English file that is no longer changes nothing', () async {
    final rig = _rig(idEnds: 30, enEnds: 20);
    await _play(rig);
    expect(rig.session.extras.subtitle.value?.language, 'id');
    await rig.session.close();
  });

  test('without translation or after a choice the file stays', () async {
    final off = _rig(
      idEnds: 30,
      enEnds: 83,
      settings: defaultSettings.copyWith(
        translation: TranslationLanguageDto.off,
      ),
    );
    await _play(off);
    expect(off.session.extras.subtitle.value?.language, 'id');
    await off.session.close();

    final rig = _rig(idEnds: 30, enEnds: 83);
    await _play(rig);
    final extras = rig.session.extras;
    await extras.pickSubtitle(
      extras.available.firstWhere((track) => track.language == 'id'),
    );
    rig.engine.emit(position: const Duration(seconds: 2));
    await pumpEventQueue();
    expect(extras.subtitle.value?.language, 'id');
    await rig.session.close();
  });
}
