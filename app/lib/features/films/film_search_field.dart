import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../widgets/pressable.dart';

class FilmSearchField extends StatefulWidget {
  const FilmSearchField({
    super.key,
    required this.placeholder,
    required this.onChanged,
    required this.onSubmitted,
  });

  final String placeholder;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  State<FilmSearchField> createState() => _FilmSearchFieldState();
}

class _FilmSearchFieldState extends State<FilmSearchField> {
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _clear() {
    _text.clear();
    widget.onSubmitted('');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _text,
      builder: (context, _) => ShadInput(
        controller: _text,
        placeholder: Text(widget.placeholder),
        textInputAction: TextInputAction.search,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        leading: const Icon(LucideIcons.search, size: 18),
        trailing: _text.text.isEmpty
            ? null
            : Pressable(
                key: const Key('clear-film-search'),
                onTap: _clear,
                label: 'Hapus pencarian',
                child: const Icon(LucideIcons.x, size: 18),
              ),
      ),
    );
  }
}
