import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/connectivity_providers.dart';
import 'detail_providers.dart';
import 'detail_request.dart';

final detailBusyProvider = Provider.autoDispose.family<bool, DetailRequest>((
  ref,
  request,
) {
  if (ref.watch(offlineProvider)) return false;
  final page = ref.watch(
    detailProvider(request).select(
      (view) => view.isLoading || (view.value?.catalog?.matching ?? false),
    ),
  );
  return page || ref.watch(seasonChainProvider(request)).isLoading;
});
