import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/collection/collection_screen.dart';
import 'package:kolektaku/src/rust/dto/library.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../../support/screen_harness.dart';
import '../detail/detail_support.dart' show ref;

ProgressDto progress(
  int id, {
  MediaKindDto kind = MediaKindDto.anime,
  double unit = 2,
  String? title,
  bool completed = false,
  double position = 600,
}) {
  return ProgressDto(
    reference: ref(id),
    kind: kind,
    unitNumber: unit,
    title: title ?? 'Judul $id',
    position: position,
    length: 1200,
    updatedAtSecs: BigInt.zero,
    completed: completed,
  );
}

FavoriteDto favorite(
  int id, {
  MediaKindDto kind = MediaKindDto.anime,
  String? title,
}) {
  return FavoriteDto(
    reference: ref(id),
    kind: kind,
    title: title ?? 'Favorit $id',
    addedAtSecs: BigInt.zero,
  );
}

Future<void> pickKind(WidgetTester tester, String kind) async {
  for (final key in ['open-filters', 'kind-$kind', 'filter-apply']) {
    final target = find.byKey(Key(key));
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }
}

Future<void> openWhole(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('Lihat semua Riwayat'));
  await tester.pumpAndSettle();
}

Future<ScreenHarness> open(
  WidgetTester tester, {
  List<ProgressDto> history = const [],
  List<ProgressDto> resumable = const [],
  List<FavoriteDto> favorites = const [],
  void Function(ScreenHarness harness)? prepare,
}) async {
  final harness = ScreenHarness();
  prepare?.call(harness);
  harness.library.historyResult = history;
  harness.library.continueResult = resumable;
  harness.library.favoriteResult = favorites;
  await harness.pump(tester, const CollectionScreen());
  return harness;
}
