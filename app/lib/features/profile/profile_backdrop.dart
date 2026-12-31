import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/fine_gradient.dart';
import '../../core/theme/screen_room.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/faded_art.dart';

const phoneVeilHeight = 76.0;
const _veilFrom = 40.0;
const _veilTo = 140.0;

class ProfileArt extends StatelessWidget {
  const ProfileArt({super.key, required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final ground = ShadTheme.of(context).colorScheme.background;
    final wide = ScreenRoom.of(context).wide;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Opacity(
          opacity: wide ? 0.5 : 0.55,
          child: SizedBox(
            height: wide ? 460 : 340,
            width: double.infinity,
            child: FadedArt(
              from: 0.2,
              to: 0.92,
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      ground.withValues(alpha: 0.62),
                      ground.withValues(alpha: 0.3),
                    ],
                  ),
                ),
                child: CoverImage(
                  url: url,
                  alignment: const Alignment(0, -0.5),
                  placeholder: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ProfileVeil extends StatelessWidget {
  const ProfileVeil({super.key, required this.scroll});

  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final ground = ShadTheme.of(context).colorScheme.background;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: scroll,
        builder: (context, child) {
          final offset = scroll.hasClients ? scroll.offset : 0.0;
          final shown = (offset - _veilFrom) / (_veilTo - _veilFrom);
          return Opacity(opacity: shown.clamp(0, 1), child: child);
        },
        child: SizedBox(
          height: phoneVeilHeight + MediaQuery.paddingOf(context).top,
          width: double.infinity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: fineGradient(
                [(0.62, ground), (1, ground.withValues(alpha: 0))],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
