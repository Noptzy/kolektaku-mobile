import 'package:flutter/widgets.dart';

import '../core/theme/kolektaku_tokens.dart';
import 'laid_out.dart';

const _mostLooks = 60;
const _restAt = 0.3;

void revealRow(BuildContext context, GlobalKey row, {int looks = _mostLooks}) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!context.mounted) return;
    final found = row.currentContext;
    if (found != null && isLaidOut(found)) {
      Scrollable.ensureVisible(
        found,
        alignment: _restAt,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : Motion.regular,
        curve: Motion.out,
      );
      return;
    }
    final position = Scrollable.maybeOf(context)?.position;
    if (position == null || looks == 0) return;
    if (position.pixels >= position.maxScrollExtent) return;
    position.jumpTo(
      (position.pixels + position.viewportDimension).clamp(
        0,
        position.maxScrollExtent,
      ),
    );
    revealRow(context, row, looks: looks - 1);
  });
  WidgetsBinding.instance.scheduleFrame();
}
