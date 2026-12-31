import '../../core/job_names.dart';
import '../../src/rust/dto/film_facts.dart';
import '../../src/rust/dto/film_makers.dart';
import '../../src/rust/dto/film_profile.dart';
import '../detail/folk/folk.dart';
import '../detail/folk/folk_lists.dart';
import '../detail/info/info_cell.dart';
import '../detail/info/info_rows.dart';
import '../profile/film_profile.dart';
import '../profile/profile_request.dart';

List<FolkEntry> castEntries(List<CastMemberDto> cast, OpenProfile open) => [
  for (final (index, member) in cast.indexed)
    (
      main: Folk(
        id: 'cast-${member.id}-$index',
        name: member.name,
        note: switch (member.character) {
          final part? => partName(part),
          null => null,
        },
        imageUrl: member.photoUrl,
        onTap: () => open(
          ProfileRequest.filmMaker(
            FilmMakerKindDto.person,
            id: member.id,
            name: member.name,
            imageUrl: member.photoUrl,
          ),
        ),
      ),
      voice: null,
    ),
];

List<Folk> crewFolk(List<CrewMemberDto> crew, OpenProfile open) => [
  for (final member in crew)
    Folk(
      id: 'crew-${member.id}',
      name: member.name,
      note: jobsLabel(member.jobs),
      imageUrl: member.photoUrl,
      onTap: () => open(
        ProfileRequest.filmMaker(
          FilmMakerKindDto.person,
          id: member.id,
          name: member.name,
          imageUrl: member.photoUrl,
        ),
      ),
    ),
];

InfoDoor firmDoors(FilmFactsDto facts, OpenProfile open) => (row, value) {
  final network = row.field == InfoField.networks;
  if (!network && row.field != InfoField.studios) return null;
  final firm = facts.firms
      .where((one) => one.isNetwork == network && one.name == value)
      .firstOrNull;
  return firm == null ? null : () => open(firmProfile(firm));
};

ProfileRequest firmProfile(FilmFirmDto firm) => ProfileRequest.filmMaker(
  firm.isNetwork ? FilmMakerKindDto.network : FilmMakerKindDto.studio,
  id: firm.id,
  name: firm.name,
  imageUrl: firm.logoUrl,
);

List<Folk> firmFolk(List<FilmFirmDto> firms, OpenProfile open) => [
  for (final (index, firm) in firms.indexed)
    Folk(
      id: 'firm-$index-${firm.name}',
      name: firm.name,
      note: firm.isNetwork ? 'Jaringan' : 'Studio',
      imageUrl: firm.logoUrl,
      isLogo: true,
      onTap: () => open(firmProfile(firm)),
    ),
];
