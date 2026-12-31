import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/home_providers.dart';
import '../../data/providers/library_providers.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import 'detail_providers.dart';
import 'detail_request.dart';

DetailRequest? knownTitleOf(DetailRequest request, DetailViewDto? view) {
  final known = view?.catalog?.detail.summary;
  final fromSite = request.reference.kind == MediaRefKind.source;
  return fromSite && known != null ? DetailRequest.catalog(known) : null;
}

class KnownTitle extends ConsumerWidget {
  const KnownTitle({super.key, required this.request, required this.builder});

  final DetailRequest request;
  final Widget Function(DetailRequest request, AsyncValue<DetailViewDto> view)
  builder;

  void _refreshLibrary(WidgetRef ref) {
    ref.invalidate(historyProvider(request.kind));
    ref.invalidate(continueProvider(request.kind));
    ref.invalidate(savedTitlesProvider(request.kind));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(detailProvider(request), (before, now) {
      final view = now.value;
      if (view != before?.value && knownTitleOf(request, view) != null) {
        _refreshLibrary(ref);
      }
    });
    final opened = ref.watch(detailProvider(request));
    final known = knownTitleOf(request, opened.value);
    if (known == null) return builder(request, opened);
    final whole = ref.watch(detailProvider(known));
    return builder(known, whole.hasValue ? whole : opened);
  }
}
