import '../../core/theme/screen_room.dart';

const _roomyWidth = 1180.0;
const _line = 1.0;

class TimeShape {
  const TimeShape._({
    required this.wide,
    required this.columns,
    required this.folded,
    required this.acrossGap,
    required this.downGap,
  });

  factory TimeShape.of(ScreenRoom room, double screenWidth) {
    if (!room.wide) {
      return const TimeShape._(
        wide: false,
        columns: 2,
        folded: 6,
        acrossGap: 12,
        downGap: 20,
      );
    }
    final roomy = screenWidth >= _roomyWidth;
    return TimeShape._(
      wide: true,
      columns: roomy ? 4 : 3,
      folded: roomy ? 8 : 6,
      acrossGap: 18,
      downGap: 28,
    );
  }

  final bool wide;
  final int columns;
  final int folded;
  final double acrossGap;
  final double downGap;

  bool isSparse(int count) => count <= 2;

  bool isBeside(int count) => count == 1 || (count == 2 && columns == 4);

  int columnsFor(int count) => isBeside(count) ? count : columns;

  double artWidth(int count, double cardWidth) {
    if (count == 2) return (cardWidth - acrossGap) / 2;
    return (cardWidth - acrossGap * (columns - 1)) / columns;
  }

  double sideGap(int count) {
    if (count == 2) return acrossGap;
    return wide ? 20 : 14;
  }

  int plotLines(int count) => !wide && count == 2 ? 2 : 3;

  double topRoom(int count, {required bool first}) {
    final line = first ? 0.0 : _line;
    if (isSparse(count)) return line + (wide ? 22 : 10);
    if (first) return 0;
    return line + (wide ? 28 : 20);
  }

  double bottomRoom(int count) {
    if (isSparse(count)) return wide ? 22 : 20;
    return wide ? 32 : 28;
  }

  double labelGap(int count) => isSparse(count) ? 6 : 12;
}
