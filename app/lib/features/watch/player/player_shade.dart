import 'package:flutter/widgets.dart';

const controlsFade = Duration(milliseconds: 240);

class PlayerShade extends StatelessWidget {
  const PlayerShade({super.key, required this.shown});

  final bool shown;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedOpacity(
      opacity: shown ? 1 : 0,
      duration: controlsFade,
      child: const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0x73000000),
              Color(0x00000000),
              Color(0x00000000),
              Color(0x8C000000),
            ],
            stops: [0, 0.24, 0.72, 1],
          ),
        ),
      ),
    ),
  );
}
