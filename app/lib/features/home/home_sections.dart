import '../../src/rust/dto/cards.dart';

List<MediaCardDto> cardsOf(HomeDto home, String sectionId) {
  for (final section in home.sections) {
    if (section.id == sectionId) return section.cards;
  }
  return const [];
}
