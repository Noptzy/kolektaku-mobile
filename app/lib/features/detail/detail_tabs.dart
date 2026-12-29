import 'package:flutter/widgets.dart';

import '../../src/rust/dto/media.dart';
import '../../widgets/tab_strip.dart';

enum DetailTab { units, characters, info, related }

String tabLabel(DetailTab tab, MediaKindDto kind) => switch (tab) {
  DetailTab.units => kind == MediaKindDto.anime ? 'Episode' : 'Chapter',
  DetailTab.characters => 'Karakter',
  DetailTab.info => 'Info',
  DetailTab.related => 'Terkait',
};

class DetailTabs extends StatelessWidget {
  const DetailTabs({
    super.key,
    required this.selected,
    required this.kind,
    required this.onChanged,
  });

  final DetailTab selected;
  final MediaKindDto kind;
  final ValueChanged<DetailTab> onChanged;

  @override
  Widget build(BuildContext context) {
    return TabStrip(
      tabs: {for (final tab in DetailTab.values) tab: tabLabel(tab, kind)},
      selected: selected,
      onChanged: onChanged,
    );
  }
}
