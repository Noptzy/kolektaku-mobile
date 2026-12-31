import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../src/rust/dto/films.dart';
import '../detail/detail_skeleton.dart';
import '../detail/page/phone_title_tools.dart';
import '../detail/page/title_state.dart';
import 'film_detail_body.dart';
import 'film_failure.dart';
import 'film_providers.dart';

class FilmDetailScreen extends ConsumerWidget {
  const FilmDetailScreen({super.key, required this.film});

  final FilmRefDto film;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opened = ref.watch(filmDetailProvider(film));
    return ToolsAnchor(
      child: ToolsBusy(
        busy: opened.isLoading,
        child: opened.when(
          loading: () => const DetailSkeleton(),
          error: (error, _) => TitleState(
            child: FilmFailure(
              error: error,
              onRetry: () => ref.invalidate(filmDetailProvider(film)),
            ),
          ),
          data: (detail) => FilmDetailBody(film: film, detail: detail),
        ),
      ),
    );
  }
}
