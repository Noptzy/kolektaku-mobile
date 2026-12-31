import 'package:flutter/foundation.dart';

@immutable
class Folk {
  const Folk({
    required this.id,
    required this.name,
    this.note,
    this.imageUrl,
    this.isLogo = false,
    this.onTap,
  });

  final String id;
  final String name;
  final String? note;
  final String? imageUrl;
  final bool isLogo;
  final VoidCallback? onTap;

  String get initial =>
      name.isEmpty ? '?' : String.fromCharCode(name.runes.first).toUpperCase();
}

typedef FolkEntry = ({Folk main, Folk? voice});
