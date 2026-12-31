import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/number_text.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../../widgets/joined_pick.dart';
import '../../widgets/joined_toggles.dart';
import 'schedule_logic.dart';
import 'schedule_notifier.dart';

class ScheduleHeader extends StatelessWidget {
  const ScheduleHeader({
    super.key,
    required this.view,
    required this.choice,
    required this.zone,
    required this.onKind,
    required this.onMine,
    required this.onPast,
  });

  final ScheduleView view;
  final ScheduleChoice choice;
  final String zone;
  final ValueChanged<ScheduleKind> onKind;
  final VoidCallback onMine;
  final VoidCallback onPast;

  Widget _kinds() => JoinedPick<ScheduleKind>(
    options: [
      for (final MapEntry(key: kind, value: count) in view.counts.entries)
        (value: kind, label: kind.label, count: count),
    ],
    selected: view.counts.containsKey(choice.kind)
        ? choice.kind
        : ScheduleKind.all,
    onChanged: onKind,
  );

  Widget _toggles() => JoinedToggles(
    toggles: [
      (
        key: const Key('schedule-mine'),
        label: 'Punyaku',
        icon: AppIcons.bookmark,
        on: choice.mine,
        onTap: onMine,
      ),
      (
        key: const Key('schedule-past'),
        label: 'Sebelumnya',
        icon: AppIcons.history,
        on: choice.past,
        onTap: onPast,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final wide = ScreenRoom.of(context).wide;
    final name = _Name(count: view.shown.length, past: choice.past, zone: zone);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Spacing.lg,
      children: wide
          ? [
              name,
              Row(
                spacing: Spacing.md,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: _kinds(),
                      ),
                    ),
                  ),
                  _toggles(),
                ],
              ),
            ]
          : [
              Row(
                spacing: Spacing.md,
                children: [
                  Expanded(child: name),
                  _toggles(),
                ],
              ),
              _kinds(),
            ],
    );
  }
}

class _Name extends StatelessWidget {
  const _Name({required this.count, required this.past, required this.zone});

  final int count;
  final bool past;
  final String zone;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final scheme = theme.colorScheme;
    final wide = ScreenRoom.of(context).wide;
    final style = words(wide ? 17 : 15, 20, even: true);
    final title = Semantics(
      header: true,
      child: Text(
        'Jadwal',
        style:
            (wide ? theme.textTheme.pageTitleWide : theme.textTheme.pageTitle)
                .copyWith(color: scheme.foreground),
      ),
    );
    final total = Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: groupedNumber(count),
            style: TextStyle(
              fontWeight: const FontWeight(650),
              color: scheme.foreground,
            ),
          ),
          TextSpan(text: past ? ' sudah tayang' : ' akan tayang'),
        ],
      ),
      style: style.copyWith(color: scheme.mutedForeground),
    );
    final place = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.secondary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(zone, style: words(13, 20, color: scheme.mutedForeground)),
    );
    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        spacing: Spacing.lg,
        children: [title, total, place],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        title,
        Wrap(
          spacing: Spacing.md,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [total, place],
        ),
      ],
    );
  }
}
