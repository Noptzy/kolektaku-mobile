import 'package:flutter/widgets.dart';

import '../../core/theme/screen_room.dart';
import '../detail/gallery/gallery_logic.dart';
import '../detail/gallery/title_gallery.dart';

List<Widget> galleryPart(String title, List<GalleryPicture> pictures) => [
  if (TitleGallery.worthShowing(pictures, null))
    SliverToBoxAdapter(
      child: Builder(
        builder: (context) => TitleGallery(
          title: title,
          pictures: pictures,
          trailer: null,
          onTrailer: (_) {},
          sides: ScreenRoom.of(context).sides,
        ),
      ),
    ),
];
