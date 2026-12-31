import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/routes.dart';
import '../../data/providers/connectivity_providers.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../detail/detail_request.dart';
import '../films/film_cards.dart';
import '../offline/offline_titles.dart';
import 'history_launch.dart';

class CollectionDoors {
  const CollectionDoors({
    required this.context,
    required this.ref,
    required this.onBack,
  });

  final BuildContext context;
  final WidgetRef ref;
  final VoidCallback onBack;

  bool needsNetwork(MediaKindDto kind, MediaRefDto reference) =>
      ref.read(offlineProvider) &&
      !ref.read(downloadedTitlesProvider).contains((
        kind: kind,
        reference: reference,
      ));

  Future<void> go(String route, Object extra) async {
    await context.push(route, extra: extra);
    onBack();
  }

  void _sayOffline() => ShadToaster.of(context).show(
    const ShadToast(description: Text('$needsInternet untuk membukanya.')),
  );

  Future<void> title(MediaKindDto kind, MediaRefDto reference) async {
    if (needsNetwork(kind, reference)) return _sayOffline();
    final film = filmRefOf(reference);
    if (film != null) return go(Routes.film, film);
    return go(Routes.detail, DetailRequest(kind: kind, reference: reference));
  }

  Future<void> resume(ProgressDto item) async {
    if (needsNetwork(item.kind, item.reference)) return _sayOffline();
    return go(historyRoute(item), historyRequest(item));
  }
}
