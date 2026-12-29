import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/gateway_providers.dart';
import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/films.dart';

typedef SeasonArgs = ({int series, int season});

final filmDetailProvider = FutureProvider.autoDispose
    .family<FilmDetailDto, FilmRefDto>(
      (ref, reference) => ref.watch(filmGatewayProvider).detail(reference),
    );

final filmEpisodesProvider = FutureProvider.autoDispose
    .family<List<FilmEpisodeDto>, SeasonArgs>(
      (ref, args) =>
          ref.watch(filmGatewayProvider).episodes(args.series, args.season),
    );

final filmProgressProvider = FutureProvider.autoDispose
    .family<List<FilmProgressDto>, FilmRefDto>(
      (ref, reference) => ref.watch(filmGatewayProvider).progressOf(reference),
    );

final waitingFilmsProvider = FutureProvider<List<FilmProgressDto>>(
  (ref) => ref.watch(filmGatewayProvider).waiting(),
);
