import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/screen_room.dart';
import '../search/search_filter_button.dart';

class CollectionHeader extends StatelessWidget {
  const CollectionHeader({
    super.key,
    required this.filterCount,
    required this.onFilter,
  });

  final int filterCount;
  final VoidCallback onFilter;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    return Padding(
      padding: ScreenRoom.of(context).sides + const EdgeInsets.only(top: 20),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                'Koleksi',
                style: theme.textTheme.headline.copyWith(
                  color: theme.colorScheme.foreground,
                ),
              ),
            ),
          ),
          SearchFilterButton(
            key: const Key('open-filters'),
            count: filterCount,
            onTap: onFilter,
          ),
        ],
      ),
    );
  }
}
