import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/theme/kolektaku_tokens.dart';
import '../../../widgets/glass_surface.dart';
import '../setting_id.dart';
import '../settings_pages.dart';
import 'hub_phone.dart' show SettingsTitle;
import 'hub_rows.dart';
import 'place_list.dart';
import 'search_box.dart';
import 'search_results.dart';
import 'support_row.dart';

const _answerWidth = 340.0;
const _answerHeight = 440.0;
const _answerFill = 0.9;

class HubWide extends StatefulWidget {
  const HubWide({
    super.key,
    required this.page,
    required this.focus,
    required this.onPage,
    required this.onSpot,
  });

  final SettingsPage page;
  final FocusNode focus;
  final ValueChanged<SettingsPage> onPage;
  final ValueChanged<SettingId> onSpot;

  @override
  State<HubWide> createState() => _HubWideState();
}

class _HubWideState extends State<HubWide> {
  final TextEditingController _typed = TextEditingController();
  final OverlayPortalController _answers = OverlayPortalController();
  final LayerLink _box = LayerLink();

  @override
  void initState() {
    super.initState();
    _typed.addListener(_sync);
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _sync() =>
      _typed.text.trim().isEmpty ? _answers.hide() : _answers.show();

  void _clear() {
    _typed.clear();
    widget.focus.requestFocus();
  }

  void _pick(SettingId id) {
    _typed.clear();
    widget.focus.unfocus();
    widget.onSpot(id);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Spacing.md,
    children: [
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: SettingsTitle(),
        ),
      ),
      CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): _typed.clear,
        },
        child: CompositedTransformTarget(
          link: _box,
          child: OverlayPortal(
            controller: _answers,
            overlayChildBuilder: _answerCard,
            child: SettingSearchBox(
              controller: _typed,
              focus: widget.focus,
              onClear: _clear,
            ),
          ),
        ),
      ),
      PlaceList(page: widget.page, onPage: widget.onPage),
      const OfflineGroup(),
      const SupportRow(),
      const ReleaseRow(),
    ],
  );

  Widget _answerCard(BuildContext context) => Positioned(
    width: _answerWidth,
    child: CompositedTransformFollower(
      link: _box,
      targetAnchor: Alignment.bottomLeft,
      offset: const Offset(0, 8),
      child: GlassSurface(
        radius: BorderRadius.circular(Radii.sheet),
        fill: _answerFill,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: _answerHeight),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(8),
            child: ValueListenableBuilder(
              valueListenable: _typed,
              builder: (context, typed, _) => SettingResults(
                typed: typed.text.trim(),
                onPick: _pick,
                full: false,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
