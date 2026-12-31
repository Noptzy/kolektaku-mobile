import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';

const imageFadeIn = Duration(milliseconds: 160);
const faceAlignment = Alignment(0, -0.56);

int? decodeWidth(double logicalWidth, double pixelRatio) {
  if (!logicalWidth.isFinite || logicalWidth <= 0) return null;
  return (logicalWidth * pixelRatio).round().clamp(1, 2048);
}

class CoverImage extends StatelessWidget {
  const CoverImage({
    super.key,
    required this.url,
    required this.placeholder,
    this.alignment = Alignment.center,
    this.sourceAspect,
  });

  final String? url;
  final Widget placeholder;
  final Alignment alignment;
  final double? sourceAspect;

  @override
  Widget build(BuildContext context) {
    final address = url;
    if (address == null || address.isEmpty) return placeholder;
    return LayoutBuilder(
      builder: (context, box) => CachedNetworkImage(
        imageUrl: address,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        alignment: alignment,
        memCacheWidth: decodeWidth(
          _drawnWidth(box),
          MediaQuery.devicePixelRatioOf(context),
        ),
        filterQuality: FilterQuality.medium,
        fadeInDuration: imageFadeIn,
        fadeOutDuration: Duration.zero,
        placeholder: (context, url) => placeholder,
        errorWidget: (context, url, error) => placeholder,
      ),
    );
  }

  double _drawnWidth(BoxConstraints box) {
    final aspect = sourceAspect;
    if (aspect == null || !box.maxHeight.isFinite) return box.maxWidth;
    final filled = box.maxHeight * aspect;
    return filled > box.maxWidth ? filled : box.maxWidth;
  }
}
