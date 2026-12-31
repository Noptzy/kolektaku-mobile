import '../../src/rust/dto/library.dart';
import '../home/resume_card.dart';

String historyKey(ProgressDto item) {
  final reference = item.reference;
  return '${reference.kind.name}:${reference.id}:${reference.source}:'
      '${reference.item}:${item.unitNumber}';
}

String _folded(String text) => text.toLowerCase().trim();

List<ProgressDto> filterHistory(List<ProgressDto> items, String query) {
  final wanted = _folded(query);
  if (wanted.isEmpty) return items;
  return [
    for (final item in items)
      if (_folded(item.title).contains(wanted) ||
          _folded(progressMeta(item)).contains(wanted))
        item,
  ];
}

String historyNoMatch(String query) =>
    'Tidak ada riwayat yang cocok dengan "$query".';
