import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import '../../widgets/pressable.dart';
import '../../widgets/swipe_sheet.dart';
import '../../widgets/source_logo.dart';
import 'source_names.dart';

String linkSubtitle(SourceLinkDto link, MediaKindDto kind) {
  final parts = <String>[
    if (link.unitCount != null) '${link.unitCount} ${unitNoun(kind)}',
    if (link.manual)
      'dipilih manual'
    else
      'kecocokan ${(link.confidence * 100).round()}%',
  ];
  return parts.join(' · ');
}

String sourceName(int index) => 'Sumber ${index + 1}';

Future<String?> showSourceSheet(
  BuildContext context, {
  required MediaKindDto kind,
  required List<SourceLinkDto> links,
  required String? current,
  SourceNames? names,
}) {
  return showSwipeSheet<String>(
    context: context,
    builder: (sheetContext) => ShadSheet(
      title: const Text('Pilih sumber'),
      description: Text(
        'Daftar ${unitNoun(kind)} mengikuti sumber yang dipilih.',
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Spacing.md),
        child: Column(
          children: [
            for (var i = 0; i < links.length; i++)
              _Row(
                label: names?.labels[links[i].source] ?? sourceName(i),
                summary: names?.summaries[links[i].source],
                facts: linkSubtitle(links[i], kind),
                link: links[i],
                selected: links[i].source == current,
                onTap: () => Navigator.of(sheetContext).pop(links[i].source),
              ),
          ],
        ),
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.facts,
    required this.link,
    required this.selected,
    required this.onTap,
    this.summary,
  });

  final String label;
  final String facts;
  final String? summary;

  final SourceLinkDto link;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    return Pressable(
      onTap: onTap,
      selected: selected,
      minSize: Sizes.touchTarget,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
        child: Row(
          children: [
            SourceLogo(sourceId: link.source, label: label),
            const SizedBox(width: Spacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.p.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(facts, style: theme.textTheme.muted),
                  if (summary != null)
                    Text(
                      summary!,
                      key: Key('source-summary-${link.source}'),
                      style: theme.textTheme.small.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                ],
              ),
            ),
            if (selected)
              Icon(
                LucideIcons.check,
                size: 20,
                color: theme.colorScheme.primary,
              ),
          ],
        ),
      ),
    );
  }
}
