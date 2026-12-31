import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/genre_names.dart';
import '../../core/plain_text.dart';
import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/screen_room.dart';
import '../../platform/url_opener.dart';
import '../../src/rust/dto/profile.dart';
import '../../widgets/near_tile.dart';
import '../detail/face/face_story.dart';
import '../detail/folk/folk.dart';
import '../detail/folk/folk_tile.dart';
import '../detail/info/link_chips.dart';
import '../detail/link_style.dart';
import 'known_logic.dart';
import 'profile_doors.dart';
import 'profile_face.dart';
import 'profile_fact_box.dart';
import 'profile_facts_logic.dart';
import 'profile_request.dart';

const _knownFrom = 1180.0;
const _knownWidth = 400.0;
const _wideGap = 32.0;
const _wideShift = 64.0;
const _partGap = 18.0;
const _voiceWidth = 320.0;
const _storyLines = 8;
const _storyWidth = 610.0;

class ProfileHead extends ConsumerWidget {
  const ProfileHead({super.key, required this.request, required this.data});

  final ProfileRequest request;
  final ProfileDto? data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final room = ScreenRoom.of(context);
    final name = data?.name ?? request.name;
    final face = ProfileFace(
      name: name,
      imageUrl: data?.imageUrl ?? request.imageUrl,
      isLogo: request.hasLogo,
    );
    final names = ProfileNames(name: name, native: data?.nativeName);
    final parts = _parts(context, ref, room);
    if (!room.wide) {
      return Padding(
        padding: room.sides,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _partGap,
          children: [
            Row(
              spacing: 16,
              children: [
                face,
                Expanded(child: names),
              ],
            ),
            ...parts,
          ],
        ),
      );
    }
    final known = MediaQuery.sizeOf(context).width < _knownFrom
        ? const <AppearanceDto>[]
        : bestKnown(bestOf(data?.appearances ?? const []));
    return Padding(
      padding: EdgeInsets.only(left: room.left + _wideShift, right: room.right),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: _wideGap,
        children: [
          face,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: _partGap,
              children: [names, ...parts],
            ),
          ),
          if (known.isNotEmpty)
            SizedBox(width: _knownWidth, child: _known(context, known)),
        ],
      ),
    );
  }

  List<Widget> _parts(BuildContext context, WidgetRef ref, ScreenRoom room) {
    final one = data;
    if (one == null) return const [];
    final facts = shownFacts(request.kind, one.facts);
    final links = shownLinks(one.links);
    final style = words(
      15,
      23,
      color: ShadTheme.of(context).colorScheme.foreground,
    );
    final told = plainText(one.description);
    final brief = briefOf(request.kind, one.appearances);
    return [
      if (facts.isNotEmpty) ProfileFactBox(facts: facts),
      if (told.isNotEmpty)
        FaceStory(
          text: told,
          style: style,
          folded: _storyLines,
          widest: _storyWidth,
        )
      else if (brief != null)
        Text(brief, style: style),
      if (links.isNotEmpty)
        LinkChips(
          links: links,
          onLink: (url) => ref.read(urlOpenerProvider).open(url),
        ),
      if (one.voice case final voice?)
        SizedBox(
          width: room.wide ? _voiceWidth : null,
          child: FolkTile(
            one: Folk(
              id: 'voice-${voice.id}',
              name: voice.name,
              imageUrl: voice.imageUrl,
              note: 'Pengisi suara, bahasa Jepang',
              onTap: () =>
                  openProfile(context, ProfileRequest.voiceActor(voice)),
            ),
          ),
        ),
    ];
  }

  Widget _known(BuildContext context, List<AppearanceDto> known) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      Text(
        'Paling dikenal',
        style: words(
          16,
          24,
          weight: 500,
          spacing: 0.15,
          color: ShadTheme.of(context).colorScheme.foreground,
        ),
      ),
      NearList(
        tint: 0.88,
        titles: [
          for (final item in known)
            (
              title: item.media.titleRomaji,
              pictureUrl: item.bannerUrl,
              facts: [
                if (item.media.year case final year?) '$year',
                ...item.media.genres.take(2).map(genreLabel),
              ].join(' · '),
              score: item.media.score,
              onTap: () => openWork(context, request, item.media),
            ),
        ],
      ),
    ],
  );
}
