import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/poster.dart';
import '../../widgets/wide_art.dart' show wideAspect;
import 'resume_art.dart';
import 'resume_card.dart';

const _onPicture = Color(0xFFFFFFFF);
const _barRest = Color(0x5CFFFFFF);
const _shade = [Color(0x00000000), Color(0x00000000), Color(0xB3000000)];

class ResumePicture extends ConsumerWidget {
  const ResumePicture({
    super.key,
    required this.progress,
    this.corners,
    this.small = false,
  });

  final ProgressDto progress;
  final BorderRadius? corners;
  final bool small;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final found = ref.watch(resumeArtProvider(openedUnit(progress)));
    final wide = found.value;
    final waiting = found.isLoading && !found.hasValue;
    return AspectRatio(
      aspectRatio: wideAspect,
      child: ClipRRect(
        borderRadius: corners ?? Radii.posterShape,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (waiting)
              const PosterPlaceholder()
            else
              CoverImage(
                url: wide ?? progress.coverUrl,
                alignment: wide == null ? faceAlignment : Alignment.center,
                placeholder: const PosterPlaceholder(),
              ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: _shade,
                  stops: [0, 0.45, 1],
                ),
              ),
            ),
            Positioned(
              left: small ? 8 : 10,
              bottom: small ? 16 : 25,
              child: Icon(
                progress.kind == MediaKindDto.anime
                    ? AppIcons.play
                    : AppIcons.book,
                size: small ? 22 : 26,
                color: _onPicture,
              ),
            ),
            Positioned(
              left: small ? 10 : 12,
              right: small ? 10 : 12,
              bottom: small ? 7 : 10,
              child: _Bar(done: resumeFraction(progress) ?? 0),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.done});

  final double done;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(2),
    child: SizedBox(
      height: 4,
      child: ColoredBox(
        color: _barRest,
        child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            key: const Key('resume-done'),
            widthFactor: done,
            heightFactor: 1,
            child: ColoredBox(color: ShadTheme.of(context).colorScheme.primary),
          ),
        ),
      ),
    ),
  );
}
