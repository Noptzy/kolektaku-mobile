import 'package:flutter/widgets.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../platform/device_kind.dart';
import '../../widgets/tonal_button.dart';

class PictureButtons extends StatelessWidget {
  const PictureButtons({
    super.key,
    required this.onCamera,
    required this.onFiles,
    this.onSample,
    this.alignment = WrapAlignment.center,
  });

  final VoidCallback onCamera;
  final VoidCallback onFiles;
  final VoidCallback? onSample;
  final WrapAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final sample = onSample;
    return Wrap(
      alignment: alignment,
      spacing: Spacing.sm,
      runSpacing: Spacing.sm,
      children: [
        if (!onWindows)
          TonalButton(
            key: const Key('take-photo'),
            label: 'Ambil foto',
            filled: true,
            onTap: onCamera,
          ),
        TonalButton(
          key: const Key('pick-file'),
          label: 'Pilih dari berkas',
          filled: onWindows,
          onTap: onFiles,
        ),
        if (sample != null)
          TonalButton(
            key: const Key('try-sample'),
            label: 'Coba dengan contoh',
            onTap: sample,
          ),
      ],
    );
  }
}
