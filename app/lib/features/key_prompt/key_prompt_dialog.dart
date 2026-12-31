import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../platform/device_kind.dart';
import '../../src/rust/dto/catalog_keys.dart';
import '../../widgets/segment_switch.dart';
import '../settings/catalog_key_card.dart';
import '../settings/catalog_key_labels.dart';
import '../settings/catalog_keys_provider.dart';

const _maxWidth = 440.0;
const keyPromptTitle = 'Aplikasi butuh kunci data';

String keyPromptReason(List<CatalogServiceDto> services) {
  final names = [for (final service in services) catalogKeyCopy(service).title]
      .join(' dan ');
  return 'Judul, gambar, dan sinopsis di Kolektaku diambil dari $names. '
      'Kuncinya gratis, cukup diambil sekali, dan hanya disimpan di $deviceName '
      'ini.';
}

class KeyPromptDialog extends ConsumerStatefulWidget {
  const KeyPromptDialog({super.key, required this.services});

  final List<CatalogServiceDto> services;

  @override
  ConsumerState<KeyPromptDialog> createState() => _KeyPromptDialogState();
}

class _KeyPromptDialogState extends ConsumerState<KeyPromptDialog> {
  late CatalogServiceDto _chosen = widget.services.first;

  @override
  Widget build(BuildContext context) {
    final keys = ref.watch(catalogKeysProvider).value;
    bool filled(CatalogServiceDto one) => keys != null && keyIsSet(keys, one);
    const gutter = EdgeInsets.symmetric(horizontal: Spacing.screenGutter);
    return ShadDialog(
      key: const Key('key-prompt'),
      radius: BorderRadius.circular(Radii.sheet),
      removeBorderRadiusWhenTiny: false,
      constraints: BoxConstraints(
        maxWidth: math.min(
          _maxWidth,
          MediaQuery.sizeOf(context).width - Spacing.screenGutter * 2,
        ),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.sm,
        vertical: Spacing.xl,
      ),
      title: const Padding(padding: gutter, child: Text(keyPromptTitle)),
      titleTextAlign: TextAlign.start,
      description: Padding(
        padding: gutter,
        child: Text(keyPromptReason(widget.services)),
      ),
      descriptionTextAlign: TextAlign.start,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.services.length > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Spacing.screenGutter,
                Spacing.lg,
                Spacing.screenGutter,
                Spacing.sm,
              ),
              child: SegmentSwitch(
                options: [
                  for (final service in widget.services)
                    (
                      key: Key('key-prompt-${service.name}'),
                      value: service,
                      label: catalogKeyCopy(service).title,
                    ),
                ],
                selected: _chosen,
                onChanged: (service) => setState(() => _chosen = service),
              ),
            ),
          CatalogKeyCard(
            key: ValueKey(_chosen),
            service: _chosen,
            active: filled(_chosen),
            titled: false,
            onChanged: () => refreshCatalogKeys(ref),
          ),
          Padding(
            padding: gutter,
            child: ShadButton.ghost(
              key: const Key('key-prompt-close'),
              width: double.infinity,
              onPressed: () => Navigator.of(context).maybePop(),
              child: Text(
                widget.services.every(filled) ? 'Selesai' : 'Nanti saja',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
