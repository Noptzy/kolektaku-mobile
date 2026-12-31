import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/routes.dart';
import '../../core/theme/screen_room.dart';
import '../../data/providers/library_providers.dart';
import '../../data/providers/schedule_providers.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/schedule.dart';
import '../../src/rust/error.dart';
import '../../widgets/cat_loader.dart';
import '../../widgets/dock_inset.dart';
import '../../widgets/error_state_view.dart';
import '../../widgets/refresh_on_visible.dart';
import '../../widgets/state_view.dart';
import '../detail/detail_request.dart';
import '../films/film_providers.dart';
import 'schedule_day.dart';
import 'schedule_header.dart';
import 'schedule_logic.dart';
import 'schedule_notifier.dart';

class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key});

  void _refreshOwn(WidgetRef ref) {
    ref.invalidate(savedTitlesProvider(MediaKindDto.anime));
    ref.invalidate(historyProvider(MediaKindDto.anime));
    ref.invalidate(filmHistoryProvider);
    ref.invalidate(scheduleSpanProvider);
  }

  void _open(BuildContext context, ScheduledTitleDto title) {
    if (title.film case final film?) {
      context.push(Routes.film, extra: film);
      return;
    }
    final anime = title.anime;
    if (anime == null) return;
    context.push(
      Routes.detail,
      extra: DetailRequest(
        kind: MediaKindDto.anime,
        reference: MediaRefDto(
          kind: MediaRefKind.catalog,
          id: anime,
          source: '',
          item: '',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final found = ref.watch(scheduleProvider);
    final titles = found.value;
    return ColoredBox(
      color: ShadTheme.of(context).colorScheme.background,
      child: RefreshOnVisible(
        onVisible: () => _refreshOwn(ref),
        child: titles == null
            ? _waiting(ref, found.error)
            : _list(context, ref, titles),
      ),
    );
  }

  Widget _waiting(WidgetRef ref, Object? problem) {
    void again() => ref.invalidate(scheduleProvider);
    return Center(
      child: switch (problem) {
        null => const CatLoader(),
        final BridgeError error => ErrorStateView(error: error, onRetry: again),
        _ => StateView.error(
          title: 'Belum bisa dimuat',
          message: 'Jadwal belum bisa diambil.',
          actionLabel: 'Coba lagi',
          onAction: again,
        ),
      },
    );
  }

  Widget _list(
    BuildContext context,
    WidgetRef ref,
    List<ScheduledTitleDto> titles,
  ) {
    final now = ref.watch(clockProvider)();
    final choice = ref.watch(scheduleChoiceProvider);
    final notifier = ref.read(scheduleChoiceProvider.notifier);
    final room = ScreenRoom.of(context);
    final view = scheduleView(
      titles,
      choice: choice,
      own: ref.watch(ownTitlesProvider),
      now: now,
    );
    final days = scheduleDays(view.shown, past: choice.past);
    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        CupertinoSliverRefreshControl(
          onRefresh: () => ref.refresh(scheduleProvider.future),
        ),
        SliverPadding(
          padding: room.sides.copyWith(
            top: room.wide ? 20 : 24,
            bottom: room.wide ? 36 : 24,
          ),
          sliver: SliverToBoxAdapter(
            child: ScheduleHeader(
              view: view,
              choice: choice,
              zone: zoneText(now.timeZoneOffset),
              onKind: notifier.pick,
              onMine: notifier.toggleMine,
              onPast: notifier.togglePast,
            ),
          ),
        ),
        if (days.isEmpty)
          SliverToBoxAdapter(
            child: StateView.empty(
              title: 'Belum ada jadwal',
              message: choice.mine
                  ? 'Judul yang kamu simpan atau tonton belum punya jadwal.'
                  : 'Belum ada yang tercatat di sini.',
            ),
          )
        else
          SliverList.builder(
            itemCount: days.length,
            itemBuilder: (context, index) => ScheduleDayRow(
              key: ValueKey((days[index].start, choice.kind)),
              day: days[index],
              now: now,
              first: index == 0,
              onOpen: (title) => _open(context, title),
            ),
          ),
        const SliverToBoxAdapter(child: DockSpace()),
      ],
    );
  }
}
