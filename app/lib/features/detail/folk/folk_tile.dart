import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../widgets/cover_image.dart';
import '../../../widgets/touch_feel.dart';
import 'folk.dart';

const folkFaceSize = 56.0;
const folkInset = 8.0;
const folkRadius = 20.0;
const _logoGround = Color(0xFFF3F1EC);
const _logoInset = 7.0;

class FolkFace extends StatelessWidget {
  const FolkFace({super.key, required this.one});

  final Folk one;

  Widget _initial(ShadColorScheme scheme) => ColoredBox(
    color: scheme.highest,
    child: Center(
      child: Text(
        one.initial,
        style: words(20, 24, weight: 600, color: scheme.mutedForeground),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final logo = one.imageUrl;
    return SizedBox.square(
      dimension: folkFaceSize,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(one.isLogo ? 14 : folkFaceSize / 2),
        child: one.isLogo && logo != null
            ? ColoredBox(
                color: _logoGround,
                child: Padding(
                  padding: const EdgeInsets.all(_logoInset),
                  child: Image.network(
                    logo,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const SizedBox.expand(),
                  ),
                ),
              )
            : CoverImage(
                url: logo,
                alignment: Alignment.topCenter,
                sourceAspect: 2 / 3,
                placeholder: _initial(scheme),
              ),
      ),
    );
  }
}

class FolkTile extends StatelessWidget {
  const FolkTile({super.key, required this.one, this.bare = false});

  final Folk one;
  final bool bare;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final note = one.note;
    return TouchFeel(
      onTap: one.onTap,
      builder: (context, {required pressed, required hovered}) => AnimatedScale(
        scale: pressed ? 0.98 : 1,
        duration: const Duration(milliseconds: 160),
        child: Container(
          padding: bare
              ? const EdgeInsets.symmetric(vertical: 6)
              : const EdgeInsets.all(folkInset),
          decoration: BoxDecoration(
            color: hovered && one.onTap != null
                ? scheme.secondary
                : bare
                ? null
                : scheme.card,
            borderRadius: BorderRadius.circular(folkRadius),
          ),
          child: Row(
            spacing: 12,
            children: [
              FolkFace(one: one),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      one.name,
                      maxLines: note == null ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: words(
                        15,
                        20,
                        weight: 550,
                        color: scheme.foreground,
                      ),
                    ),
                    if (note != null && note.isNotEmpty)
                      Text(
                        note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: words(13, 18, color: scheme.mutedForeground),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FolkPair extends StatelessWidget {
  const FolkPair({super.key, required this.main, required this.voice});

  final Folk main;
  final Folk voice;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(folkRadius),
    child: ColoredBox(
      color: ShadTheme.of(context).colorScheme.card,
      child: Row(
        children: [
          Expanded(child: _Side(one: main, voice: false)),
          Expanded(child: _Side(one: voice, voice: true)),
        ],
      ),
    ),
  );
}

class _Side extends StatelessWidget {
  const _Side({required this.one, required this.voice});

  final Folk one;
  final bool voice;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final name = Expanded(
      child: Text(
        one.name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: voice ? TextAlign.end : TextAlign.start,
        style: words(
          14,
          18,
          weight: voice ? 450 : 550,
          color: voice ? scheme.mutedForeground : scheme.foreground,
        ),
      ),
    );
    final face = FolkFace(one: one);
    return TouchFeel(
      key: ValueKey(one.id),
      onTap: one.onTap,
      label: voice ? 'Pengisi suara ${one.name}' : null,
      builder: (context, {required pressed, required hovered}) =>
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(folkInset),
            decoration: BoxDecoration(
              color: hovered ? scheme.secondary : null,
              borderRadius: BorderRadius.circular(folkRadius),
            ),
            child: Row(
              spacing: 10,
              children: voice ? [name, face] : [face, name],
            ),
          ),
    );
  }
}
