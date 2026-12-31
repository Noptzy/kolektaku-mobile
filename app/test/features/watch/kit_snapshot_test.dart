import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/kit_snapshot.dart';
import 'package:media_kit/media_kit.dart';

const _tracks = [
  VideoTrack('auto', null, null),
  VideoTrack('no', null, null),
  VideoTrack('1', null, null, h: 480, bitrate: 900),
  VideoTrack('2', null, null, h: 1080, bitrate: 3000),
  VideoTrack('3', null, null, h: 1080, bitrate: 5000),
];

void main() {
  test('only an error before the video starts stops playback', () {
    expect(
      stopsPlayback('Failed to open https://a.', length: Duration.zero),
      isTrue,
    );
    expect(
      stopsPlayback(
        'Failed to open https://a.',
        length: const Duration(minutes: 1),
      ),
      isFalse,
    );
    expect(
      stopsPlayback('Error decoding audio.', length: Duration.zero),
      isFalse,
    );
  });

  test('the player state becomes a snapshot', () {
    const state = PlayerState(
      playing: true,
      buffering: true,
      position: Duration(seconds: 5),
      duration: Duration(seconds: 20),
      buffer: Duration(seconds: 9),
      rate: 1.5,
    );
    final shown = snapshotOf(state);
    expect(shown.position, const Duration(seconds: 5));
    expect(shown.loaded, const Duration(seconds: 9));
    expect(shown.speed, 1.5);
    expect(shown.playing && shown.buffering, isTrue);
    final broken = snapshotOf(state, failure: 'mati');
    expect(broken.failure, 'mati');
    expect(broken.playing || broken.buffering, isFalse);
  });

  test('qualities keep the best track of each height', () {
    final found = qualitiesOf(_tracks);
    expect(found.map((one) => (one.id, one.label)), [
      ('3', '1080p'),
      ('1', '480p'),
    ]);
    expect(trackFor('3', _tracks).id, '3');
    expect(trackFor('9', _tracks).id, 'auto');
    expect(trackFor(null, _tracks).id, 'auto');
  });
}
