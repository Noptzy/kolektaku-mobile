import 'package:flutter/widgets.dart';

class ActiveFilter {
  const ActiveFilter({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;
}
