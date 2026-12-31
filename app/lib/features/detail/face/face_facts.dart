import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../widgets/score_badge.dart';
import 'title_facts.dart';

const _size = 15.0;
const _line = 20.0;

class FaceFacts extends StatelessWidget {
  const FaceFacts({
    super.key,
    required this.score,
    required this.facts,
    this.onFact,
  });

  final double? score;
  final List<TitleFact> facts;
  final VoidCallback? Function(TitleFact fact)? onFact;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final value = score;
    final quiet = words(_size, _line, color: scheme.mutedForeground);
    return Wrap(
      spacing: 10,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (value != null && value > 0)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Icon(AppIcons.star, size: 16, color: scheme.score),
              Text(
                scoreText(value),
                style: words(
                  _size,
                  _line,
                  weight: 500,
                  even: true,
                  color: scheme.foreground,
                ),
              ),
            ],
          ),
        if (facts.isNotEmpty)
          Text.rich(
            TextSpan(
              children: [
                for (final (index, fact) in facts.indexed) ...[
                  if (index > 0) const TextSpan(text: ' · '),
                  _part(fact, quiet),
                ],
              ],
            ),
            key: const Key('title-facts'),
            style: quiet,
          ),
      ],
    );
  }

  InlineSpan _part(TitleFact fact, TextStyle style) {
    final tap = onFact?.call(fact);
    if (tap == null) return TextSpan(text: fact.text);
    return WidgetSpan(
      alignment: PlaceholderAlignment.baseline,
      baseline: TextBaseline.alphabetic,
      child: Semantics(
        button: true,
        child: GestureDetector(
          key: Key('fact-${fact.kind.name}'),
          behavior: HitTestBehavior.opaque,
          onTap: tap,
          child: Text(fact.text, style: style),
        ),
      ),
    );
  }
}
