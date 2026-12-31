import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/library_providers.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/schedule.dart';
import '../films/film_cards.dart';
import '../films/film_providers.dart';
import 'schedule_logic.dart';

typedef ScheduleChoice = ({ScheduleKind kind, bool mine, bool past});
typedef ScheduleView = ({
  List<ScheduledTitleDto> shown,
  Map<ScheduleKind, int> counts,
});

class ScheduleNotifier extends Notifier<ScheduleChoice> {
  @override
  ScheduleChoice build() => (kind: ScheduleKind.all, mine: false, past: false);

  void pick(ScheduleKind kind) =>
      state = (kind: kind, mine: state.mine, past: state.past);

  void toggleMine() =>
      state = (kind: state.kind, mine: !state.mine, past: state.past);

  void togglePast() =>
      state = (kind: state.kind, mine: state.mine, past: !state.past);
}

final scheduleChoiceProvider =
    NotifierProvider<ScheduleNotifier, ScheduleChoice>(ScheduleNotifier.new);

Object _ownKey(MediaRefDto reference) =>
    filmRefOf(reference) ??
    (reference.kind == MediaRefKind.catalog ? reference.id : reference);

Object scheduledKey(ScheduledTitleDto title) =>
    title.film ?? title.anime ?? title;

final ownTitlesProvider = Provider.autoDispose<Set<Object>>(
  (ref) => {
    for (final saved
        in ref.watch(savedTitlesProvider(MediaKindDto.anime)).value ?? const [])
      _ownKey(saved.reference),
    for (final seen
        in ref.watch(historyProvider(MediaKindDto.anime)).value ?? const [])
      _ownKey(seen.reference),
    for (final seen in ref.watch(filmHistoryProvider).value ?? const [])
      _ownKey(seen.reference),
  },
);

ScheduleView scheduleView(
  List<ScheduledTitleDto> titles, {
  required ScheduleChoice choice,
  required Set<Object> own,
  required DateTime now,
}) {
  final known = {for (final title in titles) kindOfTitle(title)};
  final base = [
    for (final title in titles)
      if (isPast(title, now) == choice.past &&
          (!choice.mine || own.contains(scheduledKey(title))))
        title,
  ];
  int count(ScheduleKind kind) =>
      base.where((title) => kindOfTitle(title) == kind).length;
  final kind = known.contains(choice.kind) ? choice.kind : ScheduleKind.all;
  return (
    shown: [
      for (final title in base)
        if (kind == ScheduleKind.all || kindOfTitle(title) == kind) title,
    ],
    counts: {
      ScheduleKind.all: base.length,
      for (final one in ScheduleKind.values)
        if (known.contains(one)) one: count(one),
    },
  );
}
