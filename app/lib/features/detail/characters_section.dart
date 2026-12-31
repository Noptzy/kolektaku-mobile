import '../../src/rust/dto/credits.dart';

VoiceActorDto? preferredVoiceActor(CharacterDto character) {
  if (character.voiceActors.isEmpty) return null;
  for (final actor in character.voiceActors) {
    if (actor.language.toLowerCase() == 'japanese') return actor;
  }
  return character.voiceActors.first;
}
