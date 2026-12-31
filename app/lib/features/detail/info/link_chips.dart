import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../src/rust/dto/links.dart';
import '../../../widgets/touch_feel.dart';
import '../link_style.dart';

class LinkChips extends StatelessWidget {
  const LinkChips({super.key, required this.links, required this.onLink});

  final List<ExternalLinkDto> links;
  final ValueChanged<String>? onLink;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [for (final link in links) _chip(link)],
  );

  Widget _chip(ExternalLinkDto link) => TouchFeel(
    key: Key('link-${link.url}'),
    onTap: () => onLink?.call(link.url),
    builder: (context, {required pressed, required hovered}) {
      final scheme = ShadTheme.of(context).colorScheme;
      return AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: hovered ? scheme.primary : scheme.highest,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          linkLabel(link.site),
          style: words(
            14,
            20,
            weight: 550,
            color: hovered ? scheme.primaryForeground : scheme.foreground,
          ),
        ),
      );
    },
  );
}
