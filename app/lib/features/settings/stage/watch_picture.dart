import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

import '../../../core/theme/kolektaku_tokens.dart';
import '../../../src/rust/dto/settings.dart';
import 'stage_frame.dart';

const sceneAsset = 'assets/preview/scene.jpg';
const _drift = Duration(seconds: 22);

double qualityBlur(QualityDto quality) => switch (quality) {
  QualityDto.auto || QualityDto.p1080 => 0,
  QualityDto.p720 => 0.6,
  QualityDto.p480 => 1.4,
  QualityDto.p360 => 2.6,
};

class WatchPicture extends StatelessWidget {
  const WatchPicture({super.key, required this.quality, required this.roomy});

  final QualityDto quality;
  final bool roomy;

  @override
  Widget build(BuildContext context) {
    final picture = Image.asset(
      sceneAsset,
      fit: BoxFit.cover,
      alignment: Alignment(0, roomy ? 0.64 : -0.4),
      width: double.infinity,
      height: double.infinity,
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(end: qualityBlur(quality)),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : Motion.regular,
      builder: (context, blur, child) => ImageFiltered(
        enabled: blur > 0,
        imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: child,
      ),
      child: StageLoop(
        time: _drift,
        sways: true,
        builder: (context, at) {
          final eased = Curves.easeInOut.transform(at);
          return FractionalTranslation(
            translation: Offset(0.03 * eased - 0.015, -0.02 * eased),
            child: Transform.scale(scale: 1.1 + 0.1 * eased, child: picture),
          );
        },
      ),
    );
  }
}
