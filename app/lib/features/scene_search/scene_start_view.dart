import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import 'picture_buttons.dart';
import 'quota_note.dart';
import 'scene_examples.dart';
import 'scene_steps.dart';

class SceneStartView extends StatelessWidget {
  const SceneStartView({
    super.key,
    required this.onCamera,
    required this.onFiles,
    required this.onSample,
    required this.quotaLeft,
  });

  final VoidCallback onCamera;
  final VoidCallback onFiles;
  final VoidCallback onSample;
  final int? quotaLeft;

  @override
  Widget build(BuildContext context) {
    final muted = ShadTheme.of(context).textTheme.muted;
    final room = ScreenRoom.of(context);
    return Padding(
      padding: room.sides + const EdgeInsets.only(bottom: Spacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: room.sectionGap,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Spacing.lg,
            children: [
              Text(
                'Pilih tangkapan layar dari anime, lalu kami carikan judul, '
                'episode, dan menitnya. Hanya frame anime asli yang dikenali.',
                style: muted,
              ),
              PictureButtons(
                onCamera: onCamera,
                onFiles: onFiles,
                onSample: onSample,
                alignment: WrapAlignment.start,
              ),
              QuotaNote(left: quotaLeft, padded: false),
            ],
          ),
          const SceneSteps(),
          const SceneExamples(),
        ],
      ),
    );
  }
}
