import 'package:flutter/widgets.dart';

import '../../src/rust/dto/novel.dart';
import 'highlight_ranges.dart';
import 'illustration_view.dart';
import 'marked_paragraph.dart';
import 'reading_look.dart';

const _side = 24.0;
const _headingGap = 28.0;
const _paragraphGap = 1.1;

typedef NovelImageFactory = ImageProvider Function(String url);

ImageProvider networkIllustration(String url) => NetworkImage(url);

class NovelBlock extends StatelessWidget {
  const NovelBlock({
    super.key,
    required this.block,
    required this.look,
    this.heading,
    this.imageFor = networkIllustration,
    this.marks = const [],
    this.onHighlight,
    this.onTapMark,
  });

  final NovelBlockDto block;
  final NovelLook look;
  final String? heading;
  final NovelImageFactory imageFor;
  final List<Marked> marks;
  final HighlightPicked? onHighlight;
  final ValueChanged<int>? onTapMark;

  Widget _content(BuildContext context) => block.isImage
      ? GestureDetector(
          key: const Key('illustration'),
          onTap: () => showIllustration(context, imageFor(block.text)),
          child: Image(
            image: imageFor(block.text),
            fit: BoxFit.fitWidth,
            errorBuilder: (context, error, stack) =>
                Text('Gambar tidak bisa dimuat.', style: look.paragraph),
          ),
        )
      : MarkedParagraph(
          text: block.text,
          style: look.paragraph,
          marks: marks,
          onHighlight: onHighlight,
          onTapMark: onTapMark,
        );

  @override
  Widget build(BuildContext context) {
    final title = heading;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: look.pageWidth),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            _side,
            0,
            _side,
            look.fontSize * _paragraphGap,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: _headingGap),
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      key: const Key('chapter-heading'),
                      style: look.heading,
                    ),
                  ),
                ),
              _content(context),
            ],
          ),
        ),
      ),
    );
  }
}

class NovelBlockList extends StatelessWidget {
  const NovelBlockList({
    super.key,
    required this.listKey,
    required this.scroll,
    required this.chapters,
    required this.look,
    required this.headingOf,
    required this.dividerAt,
    required this.onTap,
    this.imageFor = networkIllustration,
    this.marksFor,
    this.onHighlight,
    this.onTapMark,
  });

  final Key listKey;
  final ScrollController scroll;
  final List<List<NovelBlockDto>> chapters;
  final NovelLook look;
  final String Function(int chapter) headingOf;
  final Widget Function(int chapter) dividerAt;
  final VoidCallback onTap;
  final NovelImageFactory imageFor;
  final List<Marked> Function(int chapter, int block, String text)? marksFor;
  final void Function(int chapter, int block, int start, int end, String quote)?
  onHighlight;
  final void Function(int chapter, int id)? onTapMark;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: onTap,
      child: ListView.builder(
        key: listKey,
        controller: scroll,
        padding: EdgeInsets.only(
          top: inset.top + 96,
          bottom: inset.bottom + 96,
        ),
        itemCount: chapters.fold<int>(
          0,
          (sum, blocks) => sum + blocks.length + 1,
        ),
        itemBuilder: (context, flat) {
          var left = flat;
          for (var chapter = 0; chapter < chapters.length; chapter++) {
            final blocks = chapters[chapter];
            if (left < blocks.length) {
              final index = left;
              final owner = chapter;
              final block = blocks[index];
              return NovelBlock(
                key: ValueKey('block-$owner-$index'),
                block: block,
                look: look,
                heading: index == 0 ? headingOf(owner) : null,
                imageFor: imageFor,
                marks: block.isImage
                    ? const []
                    : marksFor?.call(owner, index, block.text) ?? const [],
                onHighlight: onHighlight == null
                    ? null
                    : (start, end, quote) =>
                          onHighlight!(owner, index, start, end, quote),
                onTapMark: onTapMark == null
                    ? null
                    : (id) => onTapMark!(owner, id),
              );
            }
            if (left == blocks.length) return dividerAt(chapter);
            left -= blocks.length + 1;
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
