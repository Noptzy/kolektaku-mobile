import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../../widgets/clip_radius.dart';

class ScenePreview extends StatelessWidget {
  const ScenePreview({super.key, required this.image});

  final Uint8List image;

  @override
  Widget build(BuildContext context) => Padding(
    padding:
        ScreenRoom.of(context).sides +
        const EdgeInsets.symmetric(vertical: Spacing.lg),
    child: ClipRadius(
      radius: Radii.card,
      child: SizedBox(
        height: 180,
        child: Image.memory(image, fit: BoxFit.cover),
      ),
    ),
  );
}
