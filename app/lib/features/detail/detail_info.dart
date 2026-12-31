import '../../core/dates.dart';
import '../../core/labels.dart';
import '../../core/plain_text.dart';
import '../../src/rust/dto/credits.dart';
import '../../src/rust/dto/links.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import '../../src/rust/dto/studio.dart';
import 'face/title_facts.dart';

class DetailInfo {
  const DetailInfo({
    required this.kind,
    required this.title,
    required this.facts,
    required this.synopsis,
    required this.genres,
    required this.limited,
    this.nativeTitle,
    this.englishTitle,
    this.kudos,
    this.author,
    this.nextUp,
    this.coverUrl,
    this.bannerUrl,
    this.score,
    this.trailer,
    this.links = const [],
    this.studios = const [],
    this.catalogId,
    this.format,
    this.year,
    this.unitCount,
    this.status,
    this.startDate,
    this.durationMinutes,
  });

  factory DetailInfo.fromView(DetailViewDto view, MediaKindDto kind) {
    final catalog = view.catalog;
    if (catalog != null) return DetailInfo._catalog(catalog, kind);
    return DetailInfo._site(view.site!, kind);
  }

  factory DetailInfo._catalog(CatalogDetailDto catalog, MediaKindDto kind) {
    final detail = catalog.detail;
    final summary = detail.summary;
    return DetailInfo(
      kind: kind,
      title: summary.titleRomaji,
      nativeTitle: summary.titleNative,
      englishTitle: summary.titleEnglish,
      kudos: standingLine(detail.standing),
      author: authorOf(detail.staff, kind),
      nextUp:
          nextUpLine(detail.nextAiring) ??
          comingLine(summary.status, detail.startDate, kind),
      coverUrl: summary.coverUrl,
      bannerUrl: detail.bannerUrl,
      facts: mediaFacts(summary, detail.durationMinutes, kind),
      score: summary.score,
      synopsis: plainText(detail.description),
      genres: summary.genres,
      limited: false,
      trailer: detail.trailer,
      links: detail.links,
      studios: detail.studios,
      catalogId: summary.id,
      format: summary.format,
      year: summary.year,
      unitCount: summary.unitCount,
      status: summary.status,
      startDate: detail.startDate,
      durationMinutes: detail.durationMinutes,
    );
  }

  factory DetailInfo._site(SiteDetailDto site, MediaKindDto kind) {
    return DetailInfo(
      kind: kind,
      title: site.title,
      englishTitle: site.alternativeTitles.firstOrNull,
      coverUrl: site.coverUrl,
      facts: plainFacts([
        site.year?.toString(),
        site.typeText,
        unitAmount(site.unitCount, kind),
      ]),
      synopsis: site.synopsis,
      genres: site.genres,
      limited: true,
      unitCount: site.unitCount,
      year: site.year,
    );
  }

  final MediaKindDto kind;
  final String title;
  final String? nativeTitle;
  final String? englishTitle;
  final String? kudos;
  final String? author;
  final String? nextUp;
  final String? coverUrl;
  final String? bannerUrl;
  final List<TitleFact> facts;
  final double? score;
  final String synopsis;
  final List<String> genres;
  final bool limited;
  final TrailerDto? trailer;
  final List<ExternalLinkDto> links;
  final List<StudioRefDto> studios;
  final BigInt? catalogId;
  final String? format;
  final int? year;
  final int? unitCount;
  final String? status;
  final DateDto? startDate;
  final int? durationMinutes;

  String get meta => [for (final fact in facts) fact.text].join(' · ');

  bool get isBook => kind != MediaKindDto.anime;

  bool get isFilm => format?.toUpperCase() == 'MOVIE' || unitCount == 1;
}

List<TitleFact> mediaFacts(
  MediaSummaryDto summary,
  int? minutes,
  MediaKindDto kind,
) => [
  if (summary.year case final year?) (text: '$year', kind: FactKind.plain),
  if (formatLabel(summary.format) case final format?)
    (text: format, kind: FactKind.format),
  if (summary.format?.toUpperCase() != 'MOVIE')
    if (unitAmount(summary.unitCount, kind) case final amount?)
      (text: amount, kind: FactKind.plain),
  if (minutes != null && minutes > 0)
    (text: briefLength(minutes), kind: FactKind.plain),
  if (shortStatus(summary.status, kind) case final state?)
    (text: state, kind: FactKind.status),
];
