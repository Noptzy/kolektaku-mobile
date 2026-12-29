import 'package:flutter/widgets.dart';

class WatchPortrait extends StatelessWidget {
  const WatchPortrait({
    super.key,
    this.header,
    required this.stage,
    required this.details,
  });

  final Widget? header;
  final Widget stage;
  final Widget details;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          ?header,
          AspectRatio(aspectRatio: 16 / 9, child: stage),
          Expanded(child: details),
        ],
      ),
    );
  }
}
