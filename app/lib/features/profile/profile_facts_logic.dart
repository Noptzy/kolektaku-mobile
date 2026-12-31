import '../../core/number_text.dart';
import '../../src/rust/dto/profile.dart';
import '../../src/rust/dto/profile_facts.dart';
import 'place_text.dart';
import 'profile_logic.dart';

const _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

const _genders = {
  'male': 'Laki-laki',
  'female': 'Perempuan',
  'non-binary': 'Non-biner',
};

const _languages = {
  'Japanese': 'Jepang',
  'English': 'Inggris',
  'Korean': 'Korea',
  'Chinese': 'Mandarin',
  'French': 'Prancis',
  'German': 'Jerman',
  'Italian': 'Italia',
  'Spanish': 'Spanyol',
  'Portuguese': 'Portugis',
};

String factLabel(FactKindDto kind) => switch (kind) {
  FactKindDto.occupations => 'Pekerjaan',
  FactKindDto.birthday => 'Lahir',
  FactKindDto.died => 'Wafat',
  FactKindDto.age => 'Umur',
  FactKindDto.gender => 'Jenis kelamin',
  FactKindDto.bloodType => 'Golongan darah',
  FactKindDto.homeTown => 'Asal',
  FactKindDto.yearsActive => 'Aktif',
  FactKindDto.language => 'Bahasa',
  FactKindDto.nicknames => 'Nama lain',
  FactKindDto.studioType => 'Jenis',
  FactKindDto.headquarters => 'Kantor pusat',
  FactKindDto.favourites => 'Disukai',
};

String? _monthName(String number) {
  final index = int.tryParse(number);
  if (index == null || index < 1 || index > 12) return null;
  return _months[index - 1];
}

String _day(String number) => '${int.tryParse(number) ?? number}';

String dateText(String raw) {
  final full = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(raw);
  if (full != null) {
    final month = _monthName(full[2]!);
    if (month != null) return '${_day(full[3]!)} $month ${full[1]}';
  }
  final noYear = RegExp(r'^--(\d{2})-(\d{2})$').firstMatch(raw);
  if (noYear != null) {
    final month = _monthName(noYear[1]!);
    if (month != null) return '${_day(noYear[2]!)} $month';
  }
  final noDay = RegExp(r'^(\d{4})-(\d{2})$').firstMatch(raw);
  if (noDay != null) {
    final month = _monthName(noDay[2]!);
    if (month != null) return '$month ${noDay[1]}';
  }
  return raw;
}

String yearsText(String raw) {
  final parts = raw.split('-');
  if (parts.length != 2 || parts[0].isEmpty) return raw;
  return parts[1].isEmpty ? 'Sejak ${parts[0]}' : '${parts[0]} – ${parts[1]}';
}

const _factOrder = [
  FactKindDto.studioType,
  FactKindDto.headquarters,
  FactKindDto.occupations,
  FactKindDto.birthday,
  FactKindDto.died,
  FactKindDto.age,
  FactKindDto.homeTown,
  FactKindDto.yearsActive,
  FactKindDto.gender,
  FactKindDto.bloodType,
  FactKindDto.language,
  FactKindDto.nicknames,
  FactKindDto.favourites,
];

const _characterOrder = [
  FactKindDto.age,
  FactKindDto.gender,
  FactKindDto.birthday,
  FactKindDto.bloodType,
  FactKindDto.nicknames,
  FactKindDto.favourites,
];

typedef ShownFact = ({FactKindDto kind, String name, String value});

List<ShownFact> shownFacts(ProfileKindDto kind, List<ProfileFactDto> facts) {
  final character = kind == ProfileKindDto.character;
  final order = character ? _characterOrder : _factOrder;
  int rank(ProfileFactDto fact) {
    final place = order.indexOf(fact.kind);
    return place < 0 ? order.length : place;
  }

  final sorted = [...facts]..sort((one, two) => rank(one).compareTo(rank(two)));
  return [
    for (final fact in sorted)
      (
        kind: fact.kind,
        name: character && fact.kind == FactKindDto.birthday
            ? 'Ulang tahun'
            : factLabel(fact.kind),
        value: factValue(fact),
      ),
  ];
}

String _ageText(String value) =>
    RegExp(r'^\d+(-\d+)?$').hasMatch(value) ? '$value tahun' : value;

String _likesText(String value) {
  final count = int.tryParse(value);
  return count == null ? value : '${shortNumber(count)} orang';
}

String factValue(ProfileFactDto fact) {
  final value = fact.value;
  return switch (fact.kind) {
    FactKindDto.birthday || FactKindDto.died => dateText(value),
    FactKindDto.gender => _genders[value.toLowerCase()] ?? value,
    FactKindDto.language => _languages[value] ?? value,
    FactKindDto.occupations =>
      value.split(', ').map(occupationLabel).join(', '),
    FactKindDto.yearsActive => yearsText(value),
    FactKindDto.favourites => _likesText(value),
    FactKindDto.age => _ageText(value),
    FactKindDto.studioType => switch (value) {
      'animation' => 'Studio animasi',
      'producer' => 'Produser atau penerbit',
      'studio' => 'Studio produksi',
      'network' => 'Jaringan TV dan streaming',
      _ => value,
    },
    FactKindDto.homeTown || FactKindDto.headquarters => placeText(value),
    FactKindDto.bloodType || FactKindDto.nicknames => value,
  };
}
