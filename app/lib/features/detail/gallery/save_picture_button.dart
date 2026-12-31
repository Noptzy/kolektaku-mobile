import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../platform/device_kind.dart';
import '../../../platform/picture_saver.dart';
import '../../../widgets/touch_feel.dart';
import 'gallery_logic.dart';

const _ink = Color(0xFFFFFFFF);
const _room = 48.0;
const _busyLight = 0.4;
const _failed = 'Gambar belum bisa disimpan. Coba lagi sebentar lagi.';

String get _savedPlace => onWindows
    ? 'Tersimpan di folder Unduhan, Kolektaku'
    : 'Tersimpan di Galeri, album Kolektaku';

class SavePictureButton extends ConsumerStatefulWidget {
  const SavePictureButton({
    super.key,
    required this.title,
    required this.pictures,
    required this.shown,
  });

  final String title;
  final List<GalleryPicture> pictures;
  final ValueListenable<int> shown;

  @override
  ConsumerState<SavePictureButton> createState() => _SavePictureButtonState();
}

class _SavePictureButtonState extends ConsumerState<SavePictureButton> {
  final Set<int> _saving = {};
  final Set<int> _saved = {};

  Future<void> _save(int index) async {
    if (_saving.contains(index)) return;
    setState(() => _saving.add(index));
    final picture = widget.pictures[index];
    final done = await ref
        .read(pictureSaverProvider)
        .save(
          picture.fullUrl,
          name: '${widget.title} - ${picture.name} ${index + 1}',
        );
    if (!mounted) return;
    setState(() {
      _saving.remove(index);
      if (done) _saved.add(index);
    });
    ShadToaster.of(context)
        .show(ShadToast(description: Text(done ? _savedPlace : _failed)));
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: widget.shown,
    builder: (context, index, _) {
      final saved = _saved.contains(index);
      return TouchFeel(
        key: const Key('picture-save'),
        onTap: () => _save(index),
        label: saved ? 'Gambar tersimpan' : 'Unduh gambar',
        builder: (context, {required pressed, required hovered}) =>
            SizedBox.square(
              dimension: _room,
              child: Center(
                child: AnimatedOpacity(
                  opacity: _saving.contains(index) ? _busyLight : 1,
                  duration: Motion.quick,
                  child: AnimatedSwitcher(
                    duration: Motion.quick,
                    child: Icon(
                      saved ? AppIcons.check : LucideIcons.download,
                      key: ValueKey(saved),
                      size: 24,
                      color: _ink,
                    ),
                  ),
                ),
              ),
            ),
      );
    },
  );
}
