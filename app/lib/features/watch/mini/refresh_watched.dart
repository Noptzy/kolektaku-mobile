import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers/home_providers.dart';
import '../../../data/providers/library_providers.dart';
import '../../../src/rust/dto/media.dart';
import '../../films/film_providers.dart';

void refreshWatched(WidgetRef ref) => ref
  ..invalidate(historyProvider(MediaKindDto.anime))
  ..invalidate(continueProvider(MediaKindDto.anime))
  ..invalidate(filmHistoryProvider)
  ..invalidate(waitingFilmsProvider);
