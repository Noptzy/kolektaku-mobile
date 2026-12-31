import 'package:flutter/widgets.dart';

import '../../../core/theme/kolektaku_tokens.dart';

class SeasonPart extends StatelessWidget {
  const SeasonPart({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.only(bottom: Spacing.md),
      child: child,
    ),
  );
}
