const _shortWatch = Duration(minutes: 1);
const _memory = Duration(minutes: 10);

class FilmTurns {
  FilmTurns({this.now = DateTime.now});

  static final FilmTurns shared = FilmTurns();

  final DateTime Function() now;
  int _turn = 0;
  DateTime? _opened;
  DateTime? _moved;

  int next({required bool again}) {
    final at = now();
    if (again) {
      if (_within(_opened, at, _shortWatch)) {
        _turn++;
        _moved = at;
      }
    } else if (!_within(_moved, at, _memory)) {
      _turn = 0;
    }
    _opened = at;
    return _turn;
  }

  bool _within(DateTime? from, DateTime at, Duration limit) =>
      from != null && at.difference(from) < limit;
}
