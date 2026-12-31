import 'dart:convert';
import 'dart:io';

import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/data/providers/title_hue_provider.dart';
import 'package:kolektaku/features/detail/detail_request.dart';
import 'package:kolektaku/src/rust/dto/art.dart';
import 'package:kolektaku/src/rust/dto/credits.dart';
import 'package:kolektaku/src/rust/dto/library.dart';
import 'package:kolektaku/src/rust/dto/links.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/sources.dart';
import 'package:kolektaku/src/rust/dto/studio.dart';

import 'design_sample.dart';
import 'sample_film_detail.dart';
import 'sample_pieces.dart';
export 'sample_pieces.dart';
import 'screen_harness.dart';

typedef SamplePage = ({
  ScreenHarness harness,
  ({String path, Object extra}) place,
});

MediaDetailDto _detail(Json item) {
  final seasons = sampleList(item, 'seasons');
  final video = (item['videos'] as List).firstOrNull as String?;
  return MediaDetailDto(
    summary: sampleSummary(item),
    bannerUrl: item['banner'] as String?,
    description: item['synopsis'] as String? ?? '',
    studios: [
      for (final firm in sampleList(item, 'firms').take(1))
        StudioRefDto(id: sampleId(firm['id']), name: firm['name'] as String),
    ],
    source: item['source'] as String?,
    season: (item['season'] as String?)?.split(' ').first,
    startDate: sampleDate(item['begin']),
    endDate: sampleDate(item['end']),
    durationMinutes: item['minutes'] as int?,
    characters: [
      for (final one in sampleList(item, 'cast')) sampleCharacter(one),
    ],
    staff: [
      for (final one in sampleList(item, 'crew'))
        StaffDto(
          id: sampleId(one['id']),
          name: one['name'] as String,
          role: switch (one['voice']) {
            'Cerita dan gambar' => 'Story & Art',
            'Cerita' => 'Story',
            'Ilustrasi' => 'Illustration',
            final other => other as String? ?? '',
          },
          imageUrl: one['image'] as String?,
        ),
    ],
    trailer: video == null
        ? null
        : TrailerDto(site: 'youtube', videoId: video.trim()),
    relations: [
      for (final one in sampleList(item, 'related'))
        RelationDto(
          relationType: seasons.any((season) => season['id'] == one['id'])
              ? 'SEQUEL'
              : 'OTHER',
          media: sampleSummary(one),
        ),
    ],
    recommendations: [
      for (final one in sampleList(item, 'similar')) sampleSummary(one),
    ],
    episodes: [
      if (item['kind'] == 'anime')
        for (final one in sampleList(item, 'list')) sampleEpisode(one),
    ],
    links: sampleLinks(item),
    standing: sampleStanding(item['rank'] as String?),
    fans: item['fans'] as int?,
    likes: item['likes'] as int?,
    themes: [...(item['themes'] ?? const []) as List].cast(),
    volumes: item['volumes'] as int?,
  );
}

List<ExternalLinkDto> sampleLinks(Json item) => [
  for (final link in sampleList(item, 'links'))
    ExternalLinkDto(
      site: link['site'] as String,
      url: link['url'] as String,
      kind: 'INFO',
    ),
];

TitleArtDto sampleArt(Json item) {
  final logo = item['logo'] as Json?;
  List<String> of(String group) => [
    for (final one in sampleList(item, 'pictures'))
      if (one['group'] == group &&
          one['full'] != item['coverHd'] &&
          one['full'] != item['cover'] &&
          one['full'] != item['banner'])
        one['full'] as String,
  ];
  return TitleArtDto(
    logo: logo == null
        ? null
        : TitleLogoDto(
            url: logo['image'] as String,
            ratio: (logo['ratio'] as num).toDouble(),
          ),
    wides: of('wide'),
    posters: of('poster'),
  );
}

SamplePage samplePage(String name) {
  final all =
      jsonDecode(File('$sampleFolder/detail.json').readAsStringSync()) as Json;
  final item = all[name] as Json;
  if (item['parts'] != null || item['partSizes'] != null) {
    return sampleFilmPage(item);
  }
  if (item['kind'] == 'film') return sampleFilmPage(item);
  final harness = ScreenHarness()..readCover = readCoverPixels;
  final summary = sampleSummary(item);
  final request = DetailRequest.catalog(summary);
  harness.catalog
    ..detailResult = DetailViewDto(
      catalog: CatalogDetailDto(
        detail: _detail(item),
        sources: const [],
        matching: false,
      ),
    )
    ..unitsResult = UnitsDto(
      source: 'contoh',
      item: 'contoh',
      units: [
        for (final one in sampleList(item, 'list'))
          UnitDto(
            id: '${one['number']}',
            number: (one['number'] as num).toDouble(),
            label: '${one['number']}',
          ),
      ],
    );
  harness.art.anime[summary.id.toInt()] = sampleArt(item);
  harness.library.historyResult = [
    if (name == 'detail') ..._watched(request, summary, 12, 1105, 1440),
    if (name == 'komik') ..._watched(request, summary, 41, 5, 12),
  ];
  return (harness: harness, place: (path: Routes.detail, extra: request));
}

List<ProgressDto> _watched(
  DetailRequest request,
  MediaSummaryDto summary,
  int now,
  double at,
  double length,
) => [
  for (var unit = now; unit > 0; unit--)
    ProgressDto(
      reference: request.reference,
      kind: request.kind,
      unitNumber: unit.toDouble(),
      title: summary.titleRomaji,
      position: at,
      length: length,
      updatedAtSecs: BigInt.from(unit),
      completed: unit < now,
    ),
];
