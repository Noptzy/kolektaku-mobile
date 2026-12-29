import 'package:flutter/widgets.dart';

import '../../src/rust/dto/films.dart';
import '../../widgets/segment_switch.dart';

String filmKindLabel(FilmKindDto kind) => switch (kind) {
  FilmKindDto.movie => 'Film',
  FilmKindDto.series => 'Series',
};

class FilmKindSwitch extends StatelessWidget {
  const FilmKindSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final FilmKindDto value;
  final ValueChanged<FilmKindDto> onChanged;

  @override
  Widget build(BuildContext context) => SegmentSwitch(
    options: [
      for (final kind in FilmKindDto.values)
        (
          key: Key('film-kind-${kind.name}'),
          value: kind,
          label: filmKindLabel(kind),
        ),
    ],
    selected: value,
    onChanged: onChanged,
  );
}
