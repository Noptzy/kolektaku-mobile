import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_text.dart';
import '../../../widgets/cat_loader.dart';

const _amber = Color(0xFFF5B82E);

class HeroBrand extends StatelessWidget {
  const HeroBrand({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: 'Kolektaku',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        Container(
          width: 40,
          height: 40,
          padding: const EdgeInsets.all(3),
          decoration: const BoxDecoration(
            color: _amber,
            shape: BoxShape.circle,
          ),
          child: Image.asset(catFaceAsset, filterQuality: FilterQuality.medium),
        ),
        Text(
          'Kolektaku',
          style: words(
            20,
            28,
            weight: 700,
            spacing: 0,
            color: ShadTheme.of(context).colorScheme.foreground,
          ),
        ),
      ],
    ),
  );
}
