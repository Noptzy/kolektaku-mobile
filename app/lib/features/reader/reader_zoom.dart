import 'dart:math' as math;

import 'package:flutter/widgets.dart';

const maxReaderZoom = 3.0;
const leastWideZoom = 0.6;
const zoomSteps = [0.6, 0.8, 1.0, 1.25, 1.5, 2.0, 2.5, maxReaderZoom];
const _snapWithin = 0.08;
const _decodeSteps = [1.0, 1.5, 2.0, maxReaderZoom];

class ReaderZoom extends ChangeNotifier {
  double zoom = 1;
  double pan = 0;
  double focalY = 0;
  double fromY = 0;
  bool pinching = false;
  double _share = 1;
  double _least = 1;
  double _settled = 1;

  bool get zoomed => zoom > 1;

  double pageWidthOf(double screen) => screen * _share;

  double widthOf(double screen) => pageWidthOf(screen) * zoom;

  double leftIn(double screen) {
    final spare = screen - widthOf(screen);
    return spare > 0 ? spare / 2 : pan;
  }

  void fit(double share, {required double least}) {
    _share = share;
    _least = least;
    zoom = math.max(zoom, least);
    _settled = zoom;
  }

  bool canStep(int by) => by > 0 ? zoom < maxReaderZoom : zoom > _least;

  void step(int by, Size screen) {
    final wanted = by == 0
        ? 1.0
        : by > 0
        ? zoomSteps.firstWhere(
            (one) => one > zoom + _snapWithin / 4,
            orElse: () => maxReaderZoom,
          )
        : zoomSteps.lastWhere(
            (one) => one < zoom - _snapWithin / 4,
            orElse: () => _least,
          );
    setZoom(wanted, screen.width, focal: screen.center(Offset.zero));
  }

  double get decodeScale => _decodeSteps.firstWhere(
    (step) => _settled <= step,
    orElse: () => maxReaderZoom,
  );

  double decodeWidthOf(double screen) => pageWidthOf(screen) * decodeScale;

  double _clampPan(double value, double screen) =>
      value.clamp(math.min(screen - widthOf(screen), 0.0), 0.0).toDouble();

  void setZoom(double value, double screen, {Offset? focal, Offset? from}) {
    final before = zoom;
    final left = leftIn(screen);
    zoom = value.clamp(_least, maxReaderZoom).toDouble();
    if (focal == null) {
      focalY = fromY = 0;
    } else {
      final held = from ?? focal;
      pan = focal.dx - (held.dx - left) * (zoom / before);
      focalY = focal.dy;
      fromY = held.dy;
    }
    pan = _clampPan(pan, screen);
    if (!pinching) _settled = zoom;
    notifyListeners();
  }

  void panBy(double dx, double screen) {
    if (!zoomed) return;
    final next = _clampPan(pan + dx, screen);
    if (next == pan) return;
    pan = next;
    notifyListeners();
  }

  void startPinch() {
    pinching = true;
    notifyListeners();
  }

  void endPinch(double screen) {
    pinching = false;
    fromY = focalY;
    if ((zoom - 1).abs() < _snapWithin) zoom = 1;
    _settled = zoom;
    pan = _clampPan(pan, screen);
    notifyListeners();
  }

  void reset() {
    zoom = _settled = 1;
    pan = 0;
    pinching = false;
    notifyListeners();
  }
}
