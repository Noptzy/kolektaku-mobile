import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/settings/parts/surface_in.dart';
import 'package:kolektaku/features/settings/stage/home_stage.dart';
import 'package:kolektaku/features/settings/stage/stage_frame.dart';
import 'package:kolektaku/features/settings/stage/watch_moment.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';

void main() {
  test('the preview plays an intro, a talk and an ending, then repeats', () {
    WatchPart part(double at) => WatchMoment(at, skips: false).part;
    expect(part(1), WatchPart.intro);
    expect(part(6), WatchPart.talk);
    expect(part(13), WatchPart.end);
    expect(const WatchMoment(15.4, skips: false).after(0.2), 0);
  });

  test('skipping the intro rushes through it', () {
    const slow = WatchMoment(2, skips: false);
    const fast = WatchMoment(2, skips: true);
    expect(fast.after(0.05) - 2, greaterThan((slow.after(0.05) - 2) * 10));
    expect(const WatchMoment(6, skips: true).rushing, isFalse);
  });

  test('a staged value rests on each step and moves between them', () {
    const steps = <StageStep>[(0, 0.2, 0), (0.4, 0.6, 1), (0.8, 1, 0)];
    double at(double now) => stagedValue(now, steps, Curves.linear);
    expect(at(0.1), 0);
    expect(at(0.3), closeTo(0.5, 0.001));
    expect(at(0.5), 1);
    expect(at(0.7), closeTo(0.5, 0.001));
    expect(at(1), 0);
  });

  test('the chosen kind comes first on the home preview', () {
    expect(homeRowOrder(HomeFocusDto.novel), [
      HomeFocusDto.novel,
      HomeFocusDto.anime,
      HomeFocusDto.film,
      HomeFocusDto.manga,
    ]);
  });

  test('a row has surfaced once it is nearly all in view', () {
    double at(double top) =>
        surfaceProgress(top: top, height: 100, viewport: 800);
    expect(at(800), 0);
    expect(at(755), closeTo(0.5, 0.001));
    expect(at(700), 1);
    expect(at(100), 1);
  });
}
