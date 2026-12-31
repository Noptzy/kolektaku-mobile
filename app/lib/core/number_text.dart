String groupedNumber(int value) {
  final digits = value.abs().toString();
  final out = StringBuffer(value < 0 ? '-' : '');
  for (var at = 0; at < digits.length; at++) {
    if (at > 0 && (digits.length - at) % 3 == 0) out.write('.');
    out.write(digits[at]);
  }
  return out.toString();
}

const _thousand = 1000;
const _billion = 1000000000;
const _steps = [(_billion, 'M'), (1000000, 'jt'), (_thousand, 'rb')];

String roundNumber(int value) =>
    _compact(value, digits: value >= _billion ? 1 : 0);

String shortNumber(int value) => _compact(value, digits: 1);

String _compact(int value, {required int digits}) {
  for (final (size, name) in _steps) {
    if (value < size) continue;
    final tenths = digits == 0
        ? (value / size).round() * 10
        : (value * 10 / size).round();
    final rest = tenths % 10;
    final whole = groupedNumber(tenths ~/ 10);
    return '$whole${rest == 0 ? '' : ',$rest'} $name';
  }
  return '$value';
}
