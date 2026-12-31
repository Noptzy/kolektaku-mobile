import '../../src/rust/dto/links.dart';

const maxShownLinks = 6;

String linkLabel(String site) {
  return switch (site.toLowerCase().trim()) {
    'official site' => 'Situs resmi',
    'x' || 'twitter' => 'X',
    _ => site,
  };
}

bool openableLink(String url) {
  final uri = Uri.tryParse(url);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

List<ExternalLinkDto> shownLinks(List<ExternalLinkDto> links) {
  final seen = <String>{};
  return [
    for (final link in links)
      if (openableLink(link.url) && seen.add(link.url)) link,
  ].take(maxShownLinks).toList();
}
