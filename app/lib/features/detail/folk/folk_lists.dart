import '../../../core/job_names.dart';
import '../../../src/rust/dto/credits.dart';
import '../../../src/rust/dto/media.dart';
import '../../../src/rust/dto/studio.dart';
import '../../../src/rust/dto/profile.dart';
import '../../profile/profile_request.dart';
import '../characters_section.dart';
import 'folk.dart';

typedef OpenProfile = void Function(ProfileRequest request);

String castTitle(MediaKindDto kind) =>
    kind == MediaKindDto.anime ? 'Karakter dan pengisi suara' : 'Karakter';

List<FolkEntry> characterEntries(
  List<CharacterDto> characters,
  MediaKindDto kind,
  OpenProfile open,
) => [
  for (final character in characters)
    (
      main: Folk(
        id: 'character-${character.id}',
        name: character.name,
        imageUrl: character.imageUrl,
        onTap: () => open(ProfileRequest.character(character)),
      ),
      voice: kind == MediaKindDto.anime
          ? _voice(character, preferredVoiceActor(character), open)
          : null,
    ),
];

Folk? _voice(CharacterDto character, VoiceActorDto? actor, OpenProfile open) =>
    actor == null
    ? null
    : Folk(
        id: 'voice-${character.id}-${actor.id}',
        name: actor.name,
        imageUrl: actor.imageUrl,
        onTap: () => open(ProfileRequest.voiceActor(actor)),
      );

List<Folk> staffFolk(List<StaffDto> staff, OpenProfile open) {
  final jobs = <BigInt, List<String>>{};
  for (final one in staff) {
    (jobs[one.id] ??= []).add(one.role);
  }
  final seen = <BigInt>{};
  return [
    for (final one in staff)
      if (seen.add(one.id))
        Folk(
          id: 'staff-${one.id}',
          name: one.name,
          note: jobsLabel(jobs[one.id]!),
          imageUrl: one.imageUrl,
          onTap: () => open(
            ProfileRequest(
              kind: ProfileKindDto.staff,
              id: one.id,
              name: one.name,
              imageUrl: one.imageUrl,
            ),
          ),
        ),
  ];
}

List<Folk> studioFolk(
  List<StudioRefDto> studios,
  void Function(StudioRefDto studio) open,
) => [
  for (final studio in studios)
    Folk(
      id: 'studio-${studio.name}',
      name: studio.name,
      note: 'Studio animasi',
      onTap: () => open(studio),
    ),
];

List<FolkEntry> plainEntries(List<Folk> folk) => [
  for (final one in folk) (main: one, voice: null),
];
