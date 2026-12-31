import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_tokens.dart';
import 'filter_links.dart';
import 'filter_model.dart';
import 'filter_section_view.dart';
import 'swipe_sheet.dart';

export 'filter_links.dart' show FilterMenu, FilterMenuOf;
export 'filter_model.dart';

Future<FilterChoice?> showFilterSheet(
  BuildContext context, {
  required List<FilterSection> sections,
  required FilterChoice current,
  required FilterChoice initial,
  FilterLinkSection? links,
  FilterMenuOf? menuOf,
}) {
  return showSwipeSheet<FilterChoice>(
    context: context,
    builder: (sheetContext) => ShadSheet(
      title: const Text('Filter'),
      child: FilterSheetBody(
        sections: sections,
        current: current,
        initial: initial,
        links: links,
        menuOf: menuOf,
        onLink: (id) {
          Navigator.of(sheetContext).pop();
          (menuOf?.call(current).links ?? links)?.onOpen(id);
        },
        onApply: (choice) => Navigator.of(sheetContext).pop(choice),
      ),
    ),
  );
}

class FilterSheetBody extends StatefulWidget {
  const FilterSheetBody({
    super.key,
    required this.sections,
    required this.current,
    required this.initial,
    required this.onApply,
    this.links,
    this.onLink,
    this.menuOf,
  });

  final FilterLinkSection? links;
  final FilterMenuOf? menuOf;
  final ValueChanged<String>? onLink;
  final List<FilterSection> sections;
  final FilterChoice current;
  final FilterChoice initial;
  final ValueChanged<FilterChoice> onApply;

  @override
  State<FilterSheetBody> createState() => _FilterSheetBodyState();
}

class _FilterSheetBodyState extends State<FilterSheetBody> {
  late FilterChoice _draft = {...widget.initial, ...widget.current};

  FilterMenu get _menu =>
      widget.menuOf?.call(_draft) ??
      (sections: widget.sections, links: widget.links);

  FilterChoice _settled(List<FilterSection> sections) => {
    ...widget.initial,
    for (final section in sections)
      if (section.options.any((option) => option.id == _draft[section.key]))
        section.key: _draft[section.key]!,
  };

  @override
  Widget build(BuildContext context) {
    final (:sections, :links) = _menu;
    final height = MediaQuery.sizeOf(context).height;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Spacing.lg,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: height * 0.55),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Spacing.lg,
                children: [
                  for (final section in sections)
                    FilterSectionView(
                      section: section,
                      selected: _draft[section.key],
                      onPick: (id) =>
                          setState(() => _draft = {..._draft, section.key: id}),
                    ),
                  if (links != null && widget.onLink != null)
                    FilterLinkBlock(section: links, onPick: widget.onLink!),
                ],
              ),
            ),
          ),
          Row(
            spacing: Spacing.md,
            children: [
              Expanded(
                child: ShadButton.outline(
                  key: const Key('filter-reset'),
                  onPressed: () => setState(() => _draft = {...widget.initial}),
                  child: const Flexible(
                    child: Text(
                      'Atur ulang',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ShadButton(
                  key: const Key('filter-apply'),
                  onPressed: () => widget.onApply(_settled(sections)),
                  child: const Flexible(
                    child: Text(
                      'Terapkan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
