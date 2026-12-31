import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';

class TrailerBackdrop extends StatelessWidget {
  const TrailerBackdrop({super.key, required this.url, required this.visible});

  final String? url;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    final address = url;
    if (!visible || address == null || address.isEmpty) {
      return const SizedBox.shrink();
    }
    return Opacity(
      opacity: 0.5,
      child: Image.network(
        address,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => const SizedBox.shrink(),
      ),
    );
  }
}

class TrailerUnavailable extends StatelessWidget {
  const TrailerUnavailable({super.key, this.code});

  final Object? code;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    return ColoredBox(
      color: const Color(0xFF000000),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(Spacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: Spacing.sm,
            children: [
              Text(
                'Trailer ini tidak bisa diputar di dalam aplikasi.',
                key: const Key('trailer-unavailable'),
                textAlign: TextAlign.center,
                style: theme.textTheme.muted,
              ),
              if (code != null)
                Text(
                  'Kode galat: $code',
                  key: const Key('trailer-error-code'),
                  style: theme.textTheme.small.copyWith(
                    color: theme.colorScheme.mutedForeground,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
