import 'package:flutter/widgets.dart';

final pageObserver = RouteObserver<PageRoute<dynamic>>();

class PageCover extends StatefulWidget {
  const PageCover({
    super.key,
    required this.onCovered,
    required this.onShown,
    required this.child,
  });

  final VoidCallback onCovered;
  final VoidCallback onShown;
  final Widget child;

  @override
  State<PageCover> createState() => _PageCoverState();
}

class _PageCoverState extends State<PageCover> with RouteAware {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) pageObserver.subscribe(this, route);
  }

  @override
  void didPushNext() => widget.onCovered();

  @override
  void didPopNext() => widget.onShown();

  @override
  void dispose() {
    pageObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
