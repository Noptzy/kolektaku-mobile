import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/screen_room.dart';
import '../../../data/providers/art_providers.dart';
import '../../../src/rust/dto/art.dart';
import '../../../src/rust/dto/credits.dart';
import '../../../src/rust/dto/media.dart';
import '../detail_info.dart';
import '../face/face_art.dart';
import '../face/face_words.dart';
import '../face/title_facts.dart';
import '../face/title_face.dart';
import '../gallery/gallery_logic.dart';
import '../gallery/picture_viewer.dart';
import '../gallery/title_gallery.dart';
import 'title_tools.dart';

class TitleArtView {
  const TitleArtView({required this.art, required this.waiting});

  factory TitleArtView.watch(WidgetRef ref, MediaRefDto reference) {
    final art = ref.watch(titleArtProvider(reference));
    return TitleArtView(
      art: art.value ?? noArt,
      waiting: art.isLoading && !art.hasValue,
    );
  }

  final TitleArtDto art;
  final bool waiting;
}

class TitleLead {
  TitleLead({
    required this.info,
    required this.look,
    required this.isFilm,
    required List<StillPicture> stills,
    required this.trailer,
  }) : pictures = galleryPictures(
         cover: info.coverUrl,
         banner: info.bannerUrl,
         art: look.art,
         stills: stills,
         trailer: trailer,
       );

  final DetailInfo info;
  final TitleArtView look;
  final bool isFilm;
  final TrailerDto? trailer;
  final List<GalleryPicture> pictures;

  VoidCallback? _posters(BuildContext context) {
    final posters = [
      for (final one in pictures)
        if (one.group == PictureGroup.poster) one,
    ];
    if (posters.isEmpty) return null;
    return () => openPictures(context, title: info.title, pictures: posters);
  }

  Widget art(BuildContext context) => FaceArt(
    coverUrl: info.coverUrl,
    wideUrl: look.art.wides.firstOrNull ?? info.bannerUrl,
    waiting: look.waiting,
    onTap: _posters(context),
  );

  Widget lead(
    BuildContext context, {
    required EdgeInsets sides,
    required TitleTools tools,
    required ValueChanged<TrailerDto> onTrailer,
    VoidCallback? Function(TitleFact fact)? onFact,
    ValueChanged<String>? onGenre,
    String? notice,
  }) {
    final room = ScreenRoom.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: room.sectionGap,
      children: [
        TitleFace(
          info: info,
          sides: sides,
          notice: notice,
          onGenre: onGenre,
          onPoster: _posters(context),
          tools: room.wide ? WideTitleTools(tools: tools) : null,
          words: FaceWords(
            info: info,
            logo: look.art.logo,
            waiting: look.waiting,
            isFilm: isFilm,
            onFact: onFact,
          ),
        ),
        if (TitleGallery.worthShowing(pictures, trailer))
          TitleGallery(
            title: info.title,
            pictures: pictures,
            trailer: trailer,
            onTrailer: onTrailer,
            sides: sides,
          ),
      ],
    );
  }
}
