import 'package:flutter/widgets.dart';

class HomeLeaveRefresh extends StatefulWidget {
  const HomeLeaveRefresh({
    super.key,
    required this.onLeave,
    required this.child,
  });

  final VoidCallback onLeave;
  final Widget child;

  @override
  State<HomeLeaveRefresh> createState() => _HomeLeaveRefreshState();
}

class _HomeLeaveRefreshState extends State<HomeLeaveRefresh> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(onHide: () => widget.onLeave());
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
