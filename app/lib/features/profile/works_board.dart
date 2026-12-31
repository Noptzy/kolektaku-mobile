import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/screen_room.dart';
import '../../src/rust/dto/profile.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/timeline/time_card.dart';
import '../../widgets/timeline/time_row.dart';
import 'profile_doors.dart';
import 'profile_request.dart';
import 'works_logic.dart';

const _markSize = 48.0;
const _markRing = 2.0;
const _boardGap = 20.0;

class WorksBoard extends StatelessWidget {
  const WorksBoard({
    super.key,
    required this.title,
    required this.unit,
    required this.rows,
    required this.from,
  });

  final String title;
  final String unit;
  final List<WorkRow> rows;
  final ProfileRequest from;

  @override
  Widget build(BuildContext context) {
    final years = yearsOf(rows);
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: _head(context)),
        SliverList.builder(
          itemCount: years.length,
          itemBuilder: (context, index) => Padding(
            padding: EdgeInsets.only(top: index == 0 ? 0 : _boardGap),
            child: _year(context, years[index]),
          ),
        ),
      ],
    );
  }

  Widget _head(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final room = ScreenRoom.of(context);
    return Padding(
      padding: room.sides.copyWith(top: room.sectionGap, bottom: _boardGap),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        spacing: 12,
        children: [
          Flexible(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: words(
                  26,
                  32,
                  weight: 700,
                  spacing: -0.5,
                  color: scheme.foreground,
                ),
              ),
            ),
          ),
          Text(
            '${rows.length} $unit',
            style: words(14, 20, color: scheme.mutedForeground),
          ),
        ],
      ),
    );
  }

  Widget _year(BuildContext context, WorkYear year) => TimeRow(
    title: year.heading,
    note: '${year.rows.length} $unit',
    count: year.rows.length,
    sticksOnPhone: false,
    card: (index, place) {
      final row = year.rows[index];
      final voiced = row.voiced;
      return TimeCard(
        data: workCard(row),
        place: place,
        mark: voiced == null ? null : _VoicedMark(one: voiced),
        onTap: () => openWork(context, from, row.item.media),
        onTitle: voiced == null
            ? null
            : () => openProfile(context, ProfileRequest.voiced(voiced)),
      );
    },
  );
}

class _VoicedMark extends StatelessWidget {
  const _VoicedMark({required this.one});

  final VoicedCharacterDto one;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: scheme.background, spreadRadius: _markRing),
        ],
      ),
      child: ClipOval(
        child: SizedBox.square(
          dimension: _markSize,
          child: CoverImage(
            url: one.imageUrl,
            sourceAspect: 2 / 3,
            placeholder: ColoredBox(color: scheme.secondary),
          ),
        ),
      ),
    );
  }
}
