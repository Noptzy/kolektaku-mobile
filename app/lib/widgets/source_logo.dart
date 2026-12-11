import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../data/providers/source_providers.dart';

const sourceLogoSize = 20.0;
const _corner = 5.0;

String logoInitial(String label) {
  final words = label.trim().split(RegExp(r'\s+'));
  final last = words.isEmpty ? '' : words.last;
  final pick = RegExp(r'^[0-9]+$').hasMatch(last) ? last : label.trim();
  return pick.isEmpty ? '?' : pick.characters.first.toUpperCase();
}

class SourceLogo extends ConsumerWidget {
  const SourceLogo({super.key, required this.sourceId, required this.label});

  final String sourceId;
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(sourceLogoProvider(sourceId)).value;
    final initial = _Initial(text: logoInitial(label));
    return ClipRRect(
      key: Key('source-logo-$sourceId'),
      borderRadius: BorderRadius.circular(_corner),
      child: SizedBox.square(
        dimension: sourceLogoSize,
        child: url == null
            ? initial
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                placeholder: (_, _) => initial,
                errorWidget: (_, _, _) => initial,
              ),
      ),
    );
  }
}

class _Initial extends StatelessWidget {
  const _Initial({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    return ColoredBox(
      color: theme.colorScheme.muted,
      child: Center(
        child: Text(
          text,
          style: theme.textTheme.small.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: theme.colorScheme.mutedForeground,
          ),
        ),
      ),
    );
  }
}
