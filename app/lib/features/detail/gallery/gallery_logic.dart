import '../../../core/picture_size.dart';
import '../../../platform/trailer_embed.dart';
import '../../../src/rust/dto/art.dart';
import '../../../src/rust/dto/credits.dart';

const _mostStills = 12;
const _enoughSharp = 4;
const fewestPictures = 2;

enum PictureGroup {
  poster('Poster', 2 / 3),
  wide('Latar', 16 / 9),
  still('Thumbnail', 16 / 9),
  frame('Cuplikan', 16 / 9);

  const PictureGroup(this.label, this.aspect);

  final String label;
  final double aspect;
}

typedef GalleryPicture = ({
  PictureGroup group,
  String name,
  String url,
  String fullUrl,
});

typedef StillPicture = ({String name, String? url});

GalleryPicture _picture(
  PictureGroup group,
  String url, {
  required String name,
  String? small,
}) => (group: group, name: name, url: small ?? url, fullUrl: url);

List<StillPicture> spreadStills(List<StillPicture> stills) {
  final all = [
    for (final still in stills)
      if (still.url?.isNotEmpty ?? false) still,
  ];
  final sharp = [
    for (final still in all)
      if (!isTinyPicture(still.url!)) still,
  ];
  final shown = sharp.length >= _enoughSharp ? sharp : all;
  final step = (shown.length / _mostStills).ceil();
  return [
    for (final (index, still) in shown.indexed)
      if (index % step == 0) still,
  ];
}

List<GalleryPicture> galleryPictures({
  required String? cover,
  required String? banner,
  required TitleArtDto art,
  required List<StillPicture> stills,
  required TrailerDto? trailer,
}) {
  final all = [
    if (cover != null) _picture(PictureGroup.poster, cover, name: 'Poster'),
    for (final url in art.posters)
      _picture(
        PictureGroup.poster,
        url,
        name: 'Poster',
        small: pictureAt(url, 'w342'),
      ),
    for (final url in [?banner, ...art.wides])
      _picture(
        PictureGroup.wide,
        url,
        name: 'Latar',
        small: pictureAt(url, 'w780'),
      ),
    for (final still in spreadStills(stills))
      _picture(
        PictureGroup.still,
        pictureAt(still.url!, 'original'),
        name: still.name,
        small: still.url,
      ),
    if (trailer != null)
      for (final url in trailerFrames(trailer.site, trailer.videoId))
        _picture(PictureGroup.frame, url, name: 'Cuplikan trailer'),
  ];
  final seen = <String>{};
  return [
    for (final one in all)
      if (one.url.startsWith('https://') && seen.add(one.fullUrl)) one,
  ];
}

String galleryCount(int trailers, int pictures) => [
  if (trailers > 0) '$trailers trailer',
  if (pictures > 0) '$pictures gambar',
].join(' · ');
