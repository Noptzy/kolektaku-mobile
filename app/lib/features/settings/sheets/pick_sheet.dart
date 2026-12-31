import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../widgets/touch_feel.dart';
import '../settings_labels.dart';
import 'settings_sheet.dart';

const _rowHeight = 52.0;
const sheetWash = Color(0x12FFFFFF);

Future<T?> pickFromSheet<T>(
  BuildContext context, {
  required String title,
  required Options<T> options,
  required T value,
}) => showSettingsSheet<T>(
  context: context,
  title: title,
  builder: (sheet) => _PickList<T>(options: options, value: value),
);

class _PickList<T> extends StatefulWidget {
  const _PickList({required this.options, required this.value});

  final Options<T> options;
  final T value;

  @override
  State<_PickList<T>> createState() => _PickListState<T>();
}

class _PickListState<T> extends State<_PickList<T>> {
  final GlobalKey _chosen = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final place = _chosen.currentContext;
      if (place != null) Scrollable.ensureVisible(place, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Column(
      spacing: 2,
      children: [
        for (final (own, label) in widget.options)
          KeyedSubtree(
            key: own == widget.value ? _chosen : null,
            child: _PickRow(
              label: label,
              chosen: own == widget.value,
              onTap: () => Navigator.of(context).pop(own),
            ),
          ),
      ],
    ),
  );
}

class _PickRow extends StatelessWidget {
  const _PickRow({
    required this.label,
    required this.chosen,
    required this.onTap,
  });

  final String label;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final ink = chosen ? scheme.onPick : scheme.foreground;
    return Semantics(
      selected: chosen,
      child: TouchFeel(
        key: Key('option-$label'),
        label: label,
        onTap: onTap,
        builder: (context, {required pressed, required hovered}) => Container(
          constraints: const BoxConstraints(minHeight: _rowHeight),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: chosen
                ? scheme.pick
                : hovered || pressed
                ? sheetWash
                : null,
            borderRadius: BorderRadius.circular(16),
          ),
          child: ExcludeSemantics(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: words(
                      16,
                      24,
                      weight: chosen ? 600 : 400,
                      color: ink,
                    ),
                  ),
                ),
                if (chosen) Icon(AppIcons.check, size: 24, color: ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
