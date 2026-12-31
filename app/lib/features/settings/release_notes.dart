import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const releaseNotesAsset = 'assets/releases.json';
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

typedef ReleasePart = ({String name, List<String> items});

class ReleaseNote {
  const ReleaseNote({
    required this.version,
    required this.date,
    required this.summary,
    required this.parts,
  });

  factory ReleaseNote.fromJson(Map<String, dynamic> json) => ReleaseNote(
    version: json['version'] as String,
    date: releaseDay(json['date'] as String),
    summary: json['summary'] as String,
    parts: [
      for (final part in json['parts'] as List)
        (
          name: (part as Map)['name'] as String,
          items: (part['items'] as List).cast<String>(),
        ),
    ],
  );

  final String version;
  final String date;
  final String summary;
  final List<ReleasePart> parts;
}

String releaseDay(String iso) {
  final day = DateTime.parse(iso);
  return '${day.day} ${_months[day.month - 1]} ${day.year}';
}

List<ReleaseNote> releaseNotesOf(String text) => [
  for (final one in jsonDecode(text) as List)
    ReleaseNote.fromJson(one as Map<String, dynamic>),
];

final releaseNotesProvider = FutureProvider<List<ReleaseNote>>(
  (ref) async => releaseNotesOf(
    await rootBundle.loadString(releaseNotesAsset, cache: false),
  ),
);
