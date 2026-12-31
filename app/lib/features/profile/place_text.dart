const _countries = {
  'usa': 'Amerika Serikat',
  'u.s': 'Amerika Serikat',
  'u.s.': 'Amerika Serikat',
  'u.s.a.': 'Amerika Serikat',
  'united states': 'Amerika Serikat',
  'united states of america': 'Amerika Serikat',
  'uk': 'Inggris Raya',
  'u.k.': 'Inggris Raya',
  'united kingdom': 'Inggris Raya',
  'japan': 'Jepang',
  'south korea': 'Korea Selatan',
  'republic of korea': 'Korea Selatan',
  'china': 'Tiongkok',
  'hong kong': 'Hong Kong',
  'canada': 'Kanada',
  'germany': 'Jerman',
  'france': 'Prancis',
  'spain': 'Spanyol',
  'italy': 'Italia',
  'netherlands': 'Belanda',
  'sweden': 'Swedia',
  'norway': 'Norwegia',
  'switzerland': 'Swiss',
  'ireland': 'Irlandia',
  'new zealand': 'Selandia Baru',
  'south africa': 'Afrika Selatan',
  'mexico': 'Meksiko',
  'brazil': 'Brasil',
  'belgium': 'Belgia',
  'poland': 'Polandia',
  'russia': 'Rusia',
  'philippines': 'Filipina',
  'singapore': 'Singapura',
  'egypt': 'Mesir',
  'greece': 'Yunani',
  'turkey': 'Turki',
};

String placeText(String raw) {
  final parts = [
    for (final part in raw.split(','))
      if (part.trim().isNotEmpty)
        part.trim().replaceAll(RegExp(r'\bPrefecture\b'), 'Prefektur'),
  ];
  if (parts.isEmpty) return raw;
  parts.last = _countries[parts.last.toLowerCase()] ?? parts.last;
  return parts.join(', ');
}
