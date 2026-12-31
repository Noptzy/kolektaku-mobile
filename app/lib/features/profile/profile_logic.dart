import '../../src/rust/dto/profile.dart';
import '../../src/rust/dto/profile_summary.dart';

const _occupations = {
  'Voice Actor': 'Pengisi suara',
  'Director': 'Sutradara',
  'Manga Artist': 'Mangaka',
  'Novelist': 'Novelis',
  'Writer': 'Penulis',
  'Illustrator': 'Ilustrator',
  'Singer': 'Penyanyi',
  'Composer': 'Komposer',
  'Animator': 'Animator',
  'Producer': 'Produser',
  'Character Designer': 'Desainer karakter',
  'Original Creator': 'Pencipta asli',
  'Sound Director': 'Sutradara suara',
  'Acting': 'Aktor',
  'Directing': 'Sutradara',
  'Writing': 'Penulis',
  'Production': 'Produser',
  'Editing': 'Penyunting',
  'Camera': 'Kamera',
  'Sound': 'Musik dan suara',
  'Art': 'Tata artistik',
  'Costume & Make-Up': 'Tata busana dan rias',
  'Visual Effects': 'Efek visual',
  'Lighting': 'Tata cahaya',
  'Crew': 'Kru',
};

String occupationLabel(String occupation) =>
    _occupations[occupation.trim()] ?? occupation.trim();

String? personSubtitle(ProfileSummaryDto person) {
  final text = person.subtitle;
  if (text == null || text.isEmpty) return null;
  return switch (person.kind) {
    ProfileKindDto.staff => text.split(', ').map(occupationLabel).join(', '),
    ProfileKindDto.character => 'Dari $text',
    ProfileKindDto.studio => 'Karya: $text',
  };
}
