import 'dart:io' show Platform;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../data/providers/gateway_providers.dart';
import '../../data/providers/library_providers.dart';
import '../../platform/notifier.dart';
import '../../src/rust/dto/cards.dart';
import '../../src/rust/dto/library.dart';
import '../films/film_cards.dart';
import '../notifications/permission_flow.dart';

typedef SavedFacts = ({double? score, int? year, String? format});

SavedFacts factsOf(MediaCardDto card) =>
    (score: card.score, year: card.year, format: card.format);

const savedMessage = 'Disimpan ke Koleksi';
const unsavedMessage = 'Dihapus dari Koleksi';

Future<void> toggleSaved(
  BuildContext context,
  WidgetRef ref,
  SavedKey title, {
  required String name,
  required SavedFacts facts,
  String? coverUrl,
}) async {
  final added = await ref
      .read(libraryGatewayProvider)
      .toggleFavorite(
        FavoriteDto(
          reference: title.reference,
          kind: title.kind,
          title: name,
          coverUrl: coverUrl,
          score: facts.score,
          year: facts.year,
          format: facts.format,
          addedAtSecs: BigInt.from(
            DateTime.now().millisecondsSinceEpoch ~/ 1000,
          ),
        ),
      );
  if (!context.mounted) return;
  ref.invalidate(savedProvider(title));
  ref.invalidate(savedTitlesProvider(title.kind));
  final follows = filmRefOf(title.reference) == null;
  if (added && follows && Platform.isAndroid) {
    await askOnFirstFavorite(context, LocalNotifier());
  }
  if (!context.mounted) return;
  ShadToaster.of(
    context,
  ).show(ShadToast(description: Text(added ? savedMessage : unsavedMessage)));
}
