import '../core/theme/screen_room.dart';

const _narrowPoster = 104.0;
const _widePoster = 150.0;

class PosterColumns {
  const PosterColumns._(this.count, this.width, this.gap, this.lineGap);

  factory PosterColumns.of(ScreenRoom room, double extent) {
    final least = room.wide ? _widePoster : _narrowPoster;
    final gap = room.cardGap;
    final count = ((extent + gap) / (least + gap)).floor().clamp(1, 99);
    return PosterColumns._(
      count,
      (extent - gap * (count - 1)) / count,
      gap,
      room.wide ? 24 : 18,
    );
  }

  final int count;
  final double width;
  final double gap;
  final double lineGap;
}
