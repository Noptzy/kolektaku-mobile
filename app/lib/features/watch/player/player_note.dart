import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_text.dart';
import '../../../widgets/cat_loader.dart';
import '../../../widgets/tonal_button.dart';
import 'player_button.dart';

const _scrim = Color(0x99000000);
const _catSize = 88.0;
const _smallCat = 64.0;
const _shortStage = 260.0;

class PlayerNote extends StatelessWidget {
  const PlayerNote({
    super.key,
    this.busy = false,
    this.title,
    this.text,
    this.onRetry,
    this.onServer,
  });

  final bool busy;
  final String? title;
  final String? text;
  final VoidCallback? onRetry;
  final VoidCallback? onServer;

  @override
  Widget build(BuildContext context) {
    final quiet = onRetry == null && onServer == null;
    return IgnorePointer(
      ignoring: quiet,
      child: ColoredBox(
        color: _scrim,
        child: LayoutBuilder(
          builder: (context, box) => Center(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth - 24),
                  child: _body(context, short: box.maxHeight < _shortStage),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, {required bool short}) {
    final scheme = ShadTheme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: short ? 10 : 16,
      children: [
        if (busy) CatLoader(size: short && text != null ? _smallCat : _catSize),
        if (title case final words1?)
          Text(
            words1,
            textAlign: TextAlign.center,
            style: words(
              16,
              24,
              weight: 500,
              spacing: 0.15,
              color: playerWhite,
            ),
          ),
        if (text case final said?)
          Text(
            said,
            key: const Key('player-note-text'),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: words(14, 20, color: scheme.mutedForeground),
          ),
        if (onRetry != null || onServer != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              if (onRetry case final again?)
                TonalButton(
                  key: const Key('retry'),
                  label: 'Coba lagi',
                  onTap: again,
                ),
              if (onServer case final server?)
                TonalButton(
                  key: const Key('note-server'),
                  label: 'Ganti server',
                  onTap: server,
                ),
            ],
          ),
      ],
    );
  }
}
