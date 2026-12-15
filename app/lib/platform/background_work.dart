import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';

import '../src/rust/api/home.dart' as home_api;
import '../src/rust/api/network.dart' as network_api;
import '../src/rust/api/prepare.dart' as prepare_api;
import '../src/rust/dto/home.dart';
import '../src/rust/dto/media.dart';

const _imageWait = Duration(seconds: 20);
const _topTen = 10;
const _heroSections = {'top_rated', 'new_week', 'finished_week', 'returning'};

abstract interface class BackgroundWork {
  Future<bool> offlineMode();

  Future<void> prepare(int budgetSecs);

  Future<List<String>> firstScreenCovers();

  Future<void> keepImage(String url);
}

class CoreBackgroundWork implements BackgroundWork {
  const CoreBackgroundWork();

  @override
  Future<bool> offlineMode() async =>
      (await network_api.networkState()).offlineMode;

  @override
  Future<void> prepare(int budgetSecs) =>
      prepare_api.prepareAhead(budgetSecs: budgetSecs);

  @override
  Future<List<String>> firstScreenCovers() async {
    final covers = <String>[];
    for (final kind in [MediaKindDto.anime, MediaKindDto.manga]) {
      final top = await home_api.homeStored(kind: kind, part_: HomePartDto.top);
      for (final section in top?.sections ?? const []) {
        final take = section.id == 'trending'
            ? _topTen
            : (_heroSections.contains(section.id) ? 1 : 0);
        covers.addAll(
          section.cards
              .take(take)
              .map((card) => card.coverUrl)
              .whereType<String>(),
        );
      }
    }
    return covers;
  }

  @override
  Future<void> keepImage(String url) {
    final done = Completer<void>();
    final stream = CachedNetworkImageProvider(url)
        .resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    void finish() {
      stream.removeListener(listener);
      if (!done.isCompleted) done.complete();
    }

    listener = ImageStreamListener(
      (_, _) => finish(),
      onError: (_, _) => finish(),
    );
    stream.addListener(listener);
    return done.future.timeout(_imageWait, onTimeout: finish);
  }
}

Future<int> keepFirstScreenCovers(BackgroundWork work) async {
  var kept = 0;
  for (final url in await work.firstScreenCovers()) {
    try {
      await work.keepImage(url);
      kept++;
    } on Object {
      continue;
    }
  }
  return kept;
}
