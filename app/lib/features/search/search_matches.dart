import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../../src/rust/dto/profile.dart';
import '../../src/rust/dto/profile_summary.dart';
import '../../widgets/section_box.dart';
import '../profile/profile_request.dart';
import 'person_row.dart';

const _leastWidth = 320.0;
const _titles = {
  ProfileKindDto.studio: 'Studio',
  ProfileKindDto.character: 'Karakter',
  ProfileKindDto.staff: 'Staf',
};

class PeopleMatches extends StatelessWidget {
  const PeopleMatches({super.key, required this.people});

  final Map<ProfileKindDto, List<ProfileSummaryDto>> people;

  @override
  Widget build(BuildContext context) {
    final gap = ScreenRoom.of(context).sectionGap;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final MapEntry(key: kind, value: title) in _titles.entries)
          if (people[kind] case final found? when found.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(bottom: gap),
              child: SectionBox(
                title: title,
                child: _Rows(people: found),
              ),
            ),
      ],
    );
  }
}

class _Rows extends StatelessWidget {
  const _Rows({required this.people});

  final List<ProfileSummaryDto> people;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        const gap = Spacing.lg;
        final across = ((box.maxWidth + gap) / (_leastWidth + gap))
            .floor()
            .clamp(1, 3);
        return Wrap(
          spacing: gap,
          children: [
            for (final person in people)
              SizedBox(
                width: (box.maxWidth - gap * (across - 1)) / across,
                child: PersonRow(
                  key: ValueKey('${person.kind.name}-${person.id}'),
                  person: person,
                  onTap: () => context.push(
                    Routes.profile,
                    extra: ProfileRequest.summary(person),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
