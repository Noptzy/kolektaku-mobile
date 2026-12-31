import '../../src/rust/dto/credits.dart';
import '../../src/rust/dto/film_profile.dart';
import '../../src/rust/dto/profile.dart';
import '../../src/rust/dto/profile_summary.dart';

class ProfileRequest {
  const ProfileRequest({
    required this.kind,
    required this.id,
    required this.name,
    this.imageUrl,
    this.maker,
  });

  factory ProfileRequest.filmMaker(
    FilmMakerKindDto maker, {
    required BigInt id,
    required String name,
    String? imageUrl,
  }) => ProfileRequest(
    kind: maker == FilmMakerKindDto.person
        ? ProfileKindDto.staff
        : ProfileKindDto.studio,
    id: id,
    name: name,
    imageUrl: imageUrl,
    maker: maker,
  );

  factory ProfileRequest.character(CharacterDto character) {
    return ProfileRequest(
      kind: ProfileKindDto.character,
      id: character.id,
      name: character.name,
      imageUrl: character.imageUrl,
    );
  }

  factory ProfileRequest.voiceActor(VoiceActorDto actor) {
    return ProfileRequest(
      kind: ProfileKindDto.staff,
      id: actor.id,
      name: actor.name,
      imageUrl: actor.imageUrl,
    );
  }

  factory ProfileRequest.voiced(VoicedCharacterDto character) {
    return ProfileRequest(
      kind: ProfileKindDto.character,
      id: character.id,
      name: character.name,
      imageUrl: character.imageUrl,
    );
  }

  factory ProfileRequest.summary(ProfileSummaryDto summary) {
    return ProfileRequest(
      kind: summary.kind,
      id: summary.id,
      name: summary.name,
      imageUrl: summary.imageUrl,
    );
  }

  final ProfileKindDto kind;
  final BigInt id;
  final String name;
  final String? imageUrl;
  final FilmMakerKindDto? maker;

  bool get hasLogo => maker != null && maker != FilmMakerKindDto.person;

  @override
  bool operator ==(Object other) =>
      other is ProfileRequest &&
      other.kind == kind &&
      other.id == id &&
      other.maker == maker;

  @override
  int get hashCode => Object.hash(kind, id, maker);
}
