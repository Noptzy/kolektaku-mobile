import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/kolektaku_color_scheme.dart';
import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import 'search_bar_icon.dart';
import 'search_filter_button.dart';

const _ring = 3.0;
const _ringAway = 7 / 3;

class SearchBarField extends StatefulWidget {
  const SearchBarField({
    super.key,
    required this.controller,
    required this.placeholder,
    required this.height,
    required this.onChanged,
    required this.onSubmitted,
    required this.onCamera,
    this.onFilter,
    this.filterCount = 0,
  });

  final TextEditingController controller;
  final String placeholder;
  final double height;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onCamera;
  final VoidCallback? onFilter;
  final int filterCount;

  @override
  State<SearchBarField> createState() => _SearchBarFieldState();
}

class _SearchBarFieldState extends State<SearchBarField> {
  final FocusNode _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _clear() {
    widget.controller.clear();
    widget.onChanged('');
    _focus.requestFocus();
  }

  Widget _input(ShadColorScheme scheme) {
    final text = words(16, 24, color: scheme.foreground);
    return ShadInput(
      controller: widget.controller,
      focusNode: _focus,
      padding: EdgeInsets.zero,
      decoration: ShadDecoration.none,
      style: text,
      placeholder: Text(
        widget.placeholder,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.fade,
      ),
      placeholderStyle: text.copyWith(color: scheme.mutedForeground),
      textInputAction: TextInputAction.search,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final wide = ScreenRoom.of(context).wide;
    return ListenableBuilder(
      listenable: Listenable.merge([widget.controller, _focus]),
      builder: (context, _) => Container(
        height: widget.height,
        padding: EdgeInsets.only(
          left: Spacing.lg,
          right: wide ? Spacing.sm : Spacing.xs,
        ),
        decoration: ShapeDecoration(
          color: scheme.secondary,
          shape: StadiumBorder(
            side: _focus.hasFocus
                ? BorderSide(
                    color: scheme.focus,
                    width: _ring,
                    strokeAlign: _ringAway,
                  )
                : BorderSide.none,
          ),
        ),
        child: Row(
          children: [
            Icon(AppIcons.search, size: 24, color: scheme.mutedForeground),
            SizedBox(width: wide ? Spacing.lg : Spacing.md),
            Expanded(child: _input(scheme)),
            if (widget.controller.text.isNotEmpty)
              SearchBarIcon(
                key: const Key('clear-search'),
                icon: AppIcons.close,
                label: 'Kosongkan pencarian',
                onTap: _clear,
              ),
            SearchBarIcon(
              key: const Key('open-camera'),
              icon: LucideIcons.camera,
              label: 'Cari dari gambar',
              onTap: widget.onCamera,
            ),
            if (widget.onFilter case final onFilter?)
              SearchFilterButton(
                key: const Key('open-filters'),
                count: widget.filterCount,
                onTap: onFilter,
              ),
          ],
        ),
      ),
    );
  }
}
