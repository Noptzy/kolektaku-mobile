import '../../src/rust/dto/cards.dart';
import '../../src/rust/dto/home.dart';

const allHomeParts = HomePartDto.values;

class HomeView {
  const HomeView({
    this.parts = const {},
    this.pending = const {...allHomeParts},
    this.failure,
  });

  final Map<HomePartDto, HomePartOutcomeDto> parts;
  final Set<HomePartDto> pending;
  final Object? failure;

  bool get hasCards => parts.values.any(
    (part) => part.sections.any((section) => section.cards.isNotEmpty),
  );

  bool get loading => pending.isNotEmpty;

  bool get busy =>
      pending.any((part) => part != HomePartDto.latest || parts[part] == null);

  bool get waiting => loading && !hasCards;

  bool get failed => !loading && !hasCards && failure != null;

  bool get stale => parts.values.any((part) => !part.fresh);

  HomeDto? get home {
    if (parts.isEmpty) return null;
    return HomeDto(
      sections: [for (final part in allHomeParts) ...?parts[part]?.sections],
      notices: [for (final part in allHomeParts) ...?parts[part]?.notices],
    );
  }

  BigInt? get oldestFetchSecs {
    BigInt? oldest;
    for (final part in parts.values) {
      final at = part.fetchedAtSecs;
      if (oldest == null || at < oldest) oldest = at;
    }
    return oldest;
  }

  HomeView withPart(HomePartDto part, HomePartOutcomeDto outcome) => HomeView(
    parts: {...parts, part: outcome},
    pending: pending,
    failure: failure,
  );

  HomeView settled(HomePartDto part) => HomeView(
    parts: parts,
    pending: {...pending}..remove(part),
    failure: failure,
  );

  HomeView failedWith(Object error) =>
      HomeView(parts: parts, pending: pending, failure: error);

  HomeView reloading(Iterable<HomePartDto> again) =>
      HomeView(parts: parts, pending: {...pending, ...again}, failure: null);
}
