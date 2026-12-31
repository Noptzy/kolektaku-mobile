import 'package:flutter/widgets.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../../widgets/shelf.dart';
import 'example_card.dart';

const _good = ExampleCard(
  key: Key('example-good'),
  good: true,
  caption: 'Gambar seperti ini berhasil',
  hint: 'Frame penuh dan lurus, langsung dari episodenya.',
  picture: SampleFrame(),
);

const _tilted = ExampleCard(
  key: Key('example-tilted'),
  good: false,
  caption: 'Sering gagal',
  hint: 'Foto layar yang miring.',
  picture: TiltedFrame(),
);

const _drawn = ExampleCard(
  key: Key('example-fanart'),
  good: false,
  caption: 'Sering gagal',
  hint: 'Gambar buatan penggemar.',
  picture: DrawnFrame(),
);

class SceneExamples extends StatelessWidget {
  const SceneExamples({super.key});

  Widget _row(List<Widget> cards) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: Spacing.md,
    children: [for (final card in cards) Expanded(child: card)],
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: Spacing.md,
    children: [
      const ShelfHead(title: 'Contoh gambar'),
      if (ScreenRoom.of(context).wide)
        _row(const [_good, _tilted, _drawn])
      else ...[
        _good,
        _row(const [_tilted, _drawn]),
      ],
    ],
  );
}
