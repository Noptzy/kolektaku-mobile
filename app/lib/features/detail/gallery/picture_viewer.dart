import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/screen_room.dart';
import '../../../widgets/full_overlay.dart';
import 'gallery_logic.dart';
import 'save_picture_button.dart';
import 'viewer_arrow.dart';

const _turn = Duration(milliseconds: 280);
const _phoneSide = 16.0;
const _wideSide = viewerArrowSize + 40;

Future<void> openPictures(
  BuildContext context, {
  required String title,
  required List<GalleryPicture> pictures,
  int first = 0,
}) async {
  final shown = ValueNotifier(first);
  await showFullOverlay(
    context,
    title: title,
    action: SavePictureButton(title: title, pictures: pictures, shown: shown),
    builder: (context) => _Pages(pictures: pictures, shown: shown),
  );
}

class _Pages extends StatefulWidget {
  const _Pages({required this.pictures, required this.shown});

  final List<GalleryPicture> pictures;
  final ValueNotifier<int> shown;

  @override
  State<_Pages> createState() => _PagesState();
}

class _PagesState extends State<_Pages> {
  late final PageController _pages = PageController(
    initialPage: widget.shown.value,
  );
  final FocusNode _keys = FocusNode(debugLabel: 'pictures');
  late int _now = widget.shown.value;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _keys.requestFocus();
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    _keys.dispose();
    super.dispose();
  }

  void _turnTo(int page) {
    setState(() => _now = page);
    widget.shown.value = page;
  }

  void _step(int by) => _pages.animateToPage(
    (_now + by).clamp(0, widget.pictures.length - 1),
    duration: _turn,
    curve: Curves.easeOutCubic,
  );

  @override
  Widget build(BuildContext context) {
    final shown = widget.pictures[_now];
    final wide = ScreenRoom.of(context).wide;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _step(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _step(1),
      },
      child: Focus(
        focusNode: _keys,
        child: Column(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    key: const Key('picture-pages'),
                    controller: _pages,
                    itemCount: widget.pictures.length,
                    onPageChanged: _turnTo,
                    itemBuilder: (context, index) => _Picture(
                      picture: widget.pictures[index],
                      side: wide ? _wideSide : _phoneSide,
                    ),
                  ),
                  if (wide && widget.pictures.length > 1) ..._arrows(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Text(
                '${shown.name} · ${_now + 1} dari ${widget.pictures.length}',
                key: const Key('picture-place'),
                style: words(
                  12,
                  16,
                  weight: 500,
                  spacing: 0.5,
                  even: true,
                  color: const Color(0xFFFFFFFF),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _arrows() => [
    ViewerArrow(
      key: const Key('picture-back'),
      side: Alignment.centerLeft,
      icon: AppIcons.left,
      label: 'Gambar sebelumnya',
      onTap: _now == 0 ? null : () => _step(-1),
    ),
    ViewerArrow(
      key: const Key('picture-next'),
      side: Alignment.centerRight,
      icon: AppIcons.right,
      label: 'Gambar berikutnya',
      onTap: _now == widget.pictures.length - 1 ? null : () => _step(1),
    ),
  ];
}

class _Picture extends StatelessWidget {
  const _Picture({required this.picture, required this.side});

  final GalleryPicture picture;
  final double side;

  Widget _whole(ImageProvider image) => SizedBox.expand(
    child: Image(
      image: image,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      excludeFromSemantics: true,
    ),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: side),
    child: Semantics(
      image: true,
      label: picture.name,
      child: CachedNetworkImage(
        imageUrl: picture.fullUrl,
        imageBuilder: (context, image) => _whole(image),
        placeholder: (context, url) =>
            _whole(CachedNetworkImageProvider(picture.url)),
        errorWidget: (context, url, error) =>
            _whole(CachedNetworkImageProvider(picture.url)),
      ),
    ),
  );
}
