import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../../src/rust/dto/profile.dart';
import '../../src/rust/error.dart';
import '../../widgets/cat_loader.dart';
import '../../widgets/error_state_view.dart';
import '../../widgets/state_view.dart';
import '../detail/page/phone_title_tools.dart';
import 'known_logic.dart';
import 'profile_backdrop.dart';
import 'profile_head.dart';
import 'profile_providers.dart';
import 'profile_request.dart';
import 'works_board.dart';
import 'works_logic.dart';

const _wideTop = 20.0;
const _phoneBackInset = 12.0;
const _stateHeight = 360.0;

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, required this.request});

  final ProfileRequest request;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    final profile = ref.watch(profileProvider(request));
    final data = profile.value;
    final room = ScreenRoom.of(context);
    final safe = MediaQuery.paddingOf(context);
    final art = bestOf(data?.appearances ?? const []).firstOrNull?.bannerUrl;
    return ColoredBox(
      color: ShadTheme.of(context).colorScheme.background,
      child: Stack(
        children: [
          if (art != null) _followScroll(ProfileArt(url: art)),
          CustomScrollView(
            controller: _scroll,
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(
                    top: safe.top + (room.wide ? _wideTop : phoneVeilHeight),
                  ),
                  child: ProfileHead(request: request, data: data),
                ),
              ),
              ...profile.when(
                loading: () => [_state(const Center(child: CatLoader()))],
                error: (error, stack) => [_state(_failure(error))],
                data: _boards,
              ),
              SliverToBoxAdapter(
                child: SizedBox(height: Spacing.xl + safe.bottom),
              ),
            ],
          ),
          if (room.wide)
            _followScroll(
              const GlassBackButton(),
              left: room.left,
              top: safe.top + _wideTop,
            )
          else ...[
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: ProfileVeil(scroll: _scroll),
            ),
            Positioned(
              left: _phoneBackInset,
              top: safe.top + _phoneBackInset,
              child: const GlassBackButton(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _followScroll(Widget child, {double? left, double top = 0}) =>
      AnimatedBuilder(
        animation: _scroll,
        builder: (context, child) => Positioned(
          left: left ?? 0,
          right: left == null ? 0 : null,
          top: top - (_scroll.hasClients ? _scroll.offset : 0),
          child: child!,
        ),
        child: child,
      );

  Widget _state(Widget child) => SliverToBoxAdapter(
    child: SizedBox(height: _stateHeight, child: child),
  );

  Widget _failure(Object error) {
    void retry() => ref.invalidate(profileProvider(widget.request));
    return error is BridgeError
        ? ErrorStateView(error: error, onRetry: retry)
        : StateView.error(
            title: 'Ada yang tidak beres',
            message: 'Profil belum bisa dimuat.',
            actionLabel: 'Coba lagi',
            onAction: retry,
          );
  }

  List<Widget> _boards(ProfileDto data) {
    final voices = voicedRows(data.appearances);
    final works = workRows(data.appearances);
    if (voices.isEmpty && works.isEmpty) {
      return const [
        SliverToBoxAdapter(
          child: StateView.empty(title: 'Belum ada judul untuk ditampilkan'),
        ),
      ];
    }
    return [
      if (voices.isNotEmpty)
        WorksBoard(
          title: 'Mengisi suara',
          unit: 'karakter',
          rows: voices,
          from: widget.request,
        ),
      if (works.isNotEmpty)
        WorksBoard(
          title: worksHeading(widget.request.kind, voices: voices.isNotEmpty),
          unit: 'judul',
          rows: works,
          from: widget.request,
        ),
    ];
  }
}
