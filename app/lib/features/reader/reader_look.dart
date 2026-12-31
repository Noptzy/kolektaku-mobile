import 'dart:math' as math;

import 'package:flutter/widgets.dart' show Size;

import '../../src/rust/dto/settings.dart';

const _widestPage = 760.0;
const _pageShare = 0.84;

typedef ReaderLook = ({ComicViewDto view, bool leftward});

const plainLook = (view: ComicViewDto.scroll, leftward: false);

extension ReaderLookWays on ReaderLook {
  bool get paged => view != ComicViewDto.scroll;

  bool get back => paged && leftward;

  int get each => view == ComicViewDto.double ? 2 : 1;
}

ComicViewDto comicViewIn(SettingsDto now, {required bool wide}) =>
    now.comicView == ComicViewDto.double && !wide
    ? ComicViewDto.single
    : now.comicView;

ReaderLook readerLookOf(SettingsDto now, {required bool wide}) => (
  view: comicViewIn(now, wide: wide),
  leftward: now.comicDirection == ComicDirectionDto.rightToLeft,
);

double readerPageWidth(Size screen, {required bool wide}) => wide
    ? math.min(screen.width, math.min(_widestPage, screen.height * _pageShare))
    : screen.width;
