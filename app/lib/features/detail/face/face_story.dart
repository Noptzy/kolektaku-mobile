import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_text.dart';
import '../../../data/providers/translation_providers.dart';
import '../../../widgets/text_action.dart';

const _folded = 4;
const _widest = 600.0;

class FaceStory extends ConsumerStatefulWidget {
  const FaceStory({
    super.key,
    required this.text,
    this.style,
    this.folded = _folded,
    this.widest = _widest,
  });

  final String text;
  final TextStyle? style;
  final int folded;
  final double widest;

  @override
  ConsumerState<FaceStory> createState() => _FaceStoryState();
}

class _FaceStoryState extends ConsumerState<FaceStory> {
  bool _open = false;
  bool _original = false;

  bool _cut(BuildContext context, String text, TextStyle style, double width) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: widget.folded,
    )..layout(maxWidth: width);
    final cut = painter.didExceedMaxLines;
    painter.dispose();
    return cut;
  }

  @override
  Widget build(BuildContext context) {
    final said = shownFor(
      ref.watch(translatedTextsProvider(TextBatch([widget.text]))),
      [widget.text],
    );
    final text = said.translated && !_original
        ? said.texts.single
        : widget.text;
    final style =
        widget.style ??
        words(
          16,
          24,
          spacing: 0.5,
          color: ShadTheme.of(context).colorScheme.mutedForeground,
        );
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: widget.widest),
      child: LayoutBuilder(
        builder: (context, box) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              text,
              key: const Key('title-story'),
              maxLines: _open ? null : widget.folded,
              overflow: _open ? TextOverflow.visible : TextOverflow.ellipsis,
              style: style,
            ),
            if (_open || _cut(context, text, style, box.maxWidth))
              Wrap(
                spacing: 24,
                children: [
                  TextAction(
                    label: _open ? 'Lebih sedikit' : 'Selengkapnya',
                    onTap: () => setState(() => _open = !_open),
                  ),
                  if (_open && said.translated)
                    TextAction(
                      key: const Key('story-original'),
                      label: _original ? 'Lihat terjemahan' : 'Lihat asli',
                      onTap: () => setState(() => _original = !_original),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
