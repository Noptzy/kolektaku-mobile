import 'package:flutter/widgets.dart';

import '../../core/theme/kolektaku_tokens.dart';
import 'catalog_key_labels.dart';
import 'settings_widgets.dart';

const _logoAsset = 'assets/credits/tmdb-logo.png';
const _logoWidth = 120.0;

class TmdbCredit extends StatelessWidget {
  const TmdbCredit({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Spacing.screenGutter,
            Spacing.lg,
            Spacing.screenGutter,
            Spacing.xs,
          ),
          child: Image.asset(
            _logoAsset,
            width: _logoWidth,
            semanticLabel: 'Logo TMDB',
          ),
        ),
        const SettingsNote(tmdbNotice),
        const SettingsNote('Daftar layanan resmi disediakan oleh JustWatch.'),
      ],
    );
  }
}
