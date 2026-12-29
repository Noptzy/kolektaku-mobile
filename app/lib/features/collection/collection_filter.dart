import '../../core/title_kind.dart';
import '../../src/rust/dto/library.dart';
import '../../widgets/filter_model.dart';
import '../films/film_cards.dart';

enum CollectionPart {
  all('Semua'),
  waiting('Lanjutkan'),
  favorites('Favorit'),
  history('Riwayat');

  const CollectionPart(this.label);

  final String label;
}

enum HistoryState {
  all('Semua'),
  unfinished('Belum selesai'),
  finished('Selesai');

  const HistoryState(this.label);

  final String label;
}

enum CollectionOrder {
  newest('Terbaru'),
  oldest('Terlama'),
  title('Judul A–Z');

  const CollectionOrder(this.label);

  final String label;
}

const _part = 'part';
const _state = 'state';
const _order = 'order';

FilterSection _section(String key, String title, List<(String, String)> all) =>
    FilterSection(
      key: key,
      title: title,
      options: [for (final (id, label) in all) FilterOption(id, label)],
    );

final collectionSections = [
  _section(_part, 'Tampilkan', [
    for (final part in CollectionPart.values) (part.name, part.label),
  ]),
  _section(_state, 'Status riwayat', [
    for (final state in HistoryState.values) (state.name, state.label),
  ]),
  _section(_order, 'Urutan', [
    for (final order in CollectionOrder.values) (order.name, order.label),
  ]),
];

class CollectionFilter {
  const CollectionFilter({
    this.kind,
    this.part = CollectionPart.all,
    this.state = HistoryState.all,
    this.order = CollectionOrder.newest,
  });

  final TitleKind? kind;
  final CollectionPart part;
  final HistoryState state;
  final CollectionOrder order;

  CollectionFilter withKind(TitleKind? kind) =>
      CollectionFilter(kind: kind, part: part, state: state, order: order);

  CollectionFilter withChoice(FilterChoice choice) => CollectionFilter(
    kind: kind,
    part: CollectionPart.values.byName(choice[_part] ?? part.name),
    state: HistoryState.values.byName(choice[_state] ?? state.name),
    order: CollectionOrder.values.byName(choice[_order] ?? order.name),
  );

  FilterChoice get choice => {
    _part: part.name,
    _state: state.name,
    _order: order.name,
  };

  List<(String, FilterChoice)> get active => [
    if (part != CollectionPart.all)
      (part.label, {_part: CollectionPart.all.name}),
    if (state != HistoryState.all)
      (state.label, {_state: HistoryState.all.name}),
    if (order != CollectionOrder.newest)
      (order.label, {_order: CollectionOrder.newest.name}),
  ];

  bool shows(CollectionPart wanted) =>
      part == CollectionPart.all || part == wanted;
}

TitleKind kindOfProgress(ProgressDto item) =>
    filmRefOf(item.reference) == null ? titleKindOf(item.kind) : TitleKind.film;

int _arrange(
  CollectionOrder order,
  (BigInt, String) left,
  (BigInt, String) right,
) => switch (order) {
  CollectionOrder.newest => right.$1.compareTo(left.$1),
  CollectionOrder.oldest => left.$1.compareTo(right.$1),
  CollectionOrder.title => left.$2.toLowerCase().compareTo(
    right.$2.toLowerCase(),
  ),
};

List<ProgressDto> arrangeHistory(
  List<ProgressDto> items,
  CollectionFilter filter,
) {
  final kept = [
    for (final item in items)
      if (filter.state == HistoryState.all ||
          item.completed == (filter.state == HistoryState.finished))
        item,
  ];
  return kept..sort(
    (left, right) => _arrange(
      filter.order,
      (left.updatedAtSecs, left.title),
      (right.updatedAtSecs, right.title),
    ),
  );
}

List<FavoriteDto> arrangeFavorites(
  List<FavoriteDto> items,
  CollectionOrder order,
) => [...items]
  ..sort(
    (left, right) => _arrange(
      order,
      (left.addedAtSecs, left.title),
      (right.addedAtSecs, right.title),
    ),
  );
