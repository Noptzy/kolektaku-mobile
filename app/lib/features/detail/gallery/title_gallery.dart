import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/screen_room.dart';
import '../../../platform/trailer_embed.dart';
import '../../../src/rust/dto/credits.dart';
import '../../../widgets/pick_strip.dart';
import '../../../widgets/row_arrows.dart';
import '../../../widgets/section_box.dart';
import 'gallery_logic.dart';
import 'picture_viewer.dart';
import 'shot_tile.dart';

const _tall = 168.0;
const _wideTall = 300.0;

class TitleGallery extends StatefulWidget {
  const TitleGallery({
    super.key,
    required this.title,
    required this.pictures,
    required this.trailer,
    required this.onTrailer,
    required this.sides,
  });

  final String title;
  final List<GalleryPicture> pictures;
  final TrailerDto? trailer;
  final ValueChanged<TrailerDto> onTrailer;
  final EdgeInsets sides;

  static bool worthShowing(
    List<GalleryPicture> pictures,
    TrailerDto? trailer,
  ) => trailer != null || pictures.length >= fewestPictures;

  @override
  State<TitleGallery> createState() => _TitleGalleryState();
}

class _TitleGalleryState extends State<TitleGallery> {
  final Set<String> _broken = {};
  final ScrollController _row = ScrollController();
  RowReach _reach = const RowReach();
  int _picked = 0;

  @override
  void dispose() {
    _row.dispose();
    super.dispose();
  }

  bool _heard(Notification notice) {
    final metrics = rowMetricsOf(notice);
    if (metrics == null) return false;
    final reach = RowReach.of(metrics);
    if (reach != _reach && mounted) setState(() => _reach = reach);
    return false;
  }

  void _drop(String url) => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) setState(() => _broken.add(url));
  });

  @override
  Widget build(BuildContext context) {
    final trailer = widget.trailer;
    final good = [
      for (final one in widget.pictures)
        if (!_broken.contains(one.url)) one,
    ];
    final groups = [
      for (final group in PictureGroup.values)
        if (good.any((one) => one.group == group)) group,
    ];
    final labels = [
      'Semua',
      if (trailer != null) 'Trailer',
      for (final group in groups) group.label,
    ];
    final picked = _picked < labels.length ? _picked : 0;
    final onlyTrailer = trailer != null && picked == 1;
    final group = picked == 0 || onlyTrailer
        ? null
        : groups[picked - (trailer == null ? 1 : 2)];
    final shown = onlyTrailer
        ? const <GalleryPicture>[]
        : [
            for (final one in good)
              if (group == null || one.group == group) one,
          ];
    final film = picked == 0 || onlyTrailer ? trailer : null;
    final leading = film == null ? 0 : 1;
    final theme = ShadTheme.of(context);
    final wide = ScreenRoom.of(context).wide;
    return SectionBox(
      title: trailer == null ? 'Galeri' : 'Trailer dan galeri',
      sides: widget.sides,
      bleeds: true,
      tools: [
        Text(
          galleryCount(leading, shown.length),
          key: const Key('gallery-count'),
          style: words(
            12,
            16,
            weight: 500,
            spacing: 0.5,
            color: theme.colorScheme.mutedForeground,
          ),
        ),
        if (wide && _reach.needed)
          RowArrows(title: 'Galeri', reach: _reach, controller: _row),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (labels.length > 2)
            PickStrip(
              key: const Key('gallery-groups'),
              labels: labels,
              selected: picked,
              sides: widget.sides,
              onPick: (index) => setState(() => _picked = index),
            ),
          SizedBox(
            height: wide ? _wideTall : _tall,
            child: NotificationListener<Notification>(
              onNotification: _heard,
              child: ListView.separated(
                key: PageStorageKey('gallery-$picked'),
                controller: _row,
                scrollDirection: Axis.horizontal,
                padding: widget.sides,
                itemCount: shown.length + leading,
                separatorBuilder: (_, _) =>
                    SizedBox(width: ScreenRoom.of(context).cardGap),
                itemBuilder: (context, index) => index < leading
                    ? ShotTile(
                        key: const Key('trailer-card'),
                        url: trailerPicture(film!),
                        aspect: 16 / 9,
                        label: 'Putar trailer',
                        playable: true,
                        onTap: () => widget.onTrailer(film),
                      )
                    : _shot(shown, index - leading),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _shot(List<GalleryPicture> shown, int index) {
    final one = shown[index];
    return ShotTile(
      key: ValueKey(one.fullUrl),
      url: one.url,
      aspect: one.group.aspect,
      label: '${one.name} ${index + 1}',
      onBroken: () => _drop(one.url),
      onTap: () => openPictures(
        context,
        title: widget.title,
        pictures: shown,
        first: index,
      ),
    );
  }
}
