import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/detail/detail_request.dart';
import 'package:kolektaku/features/profile/profile_request.dart';
import 'package:kolektaku/features/profile/profile_screen.dart';
import 'package:kolektaku/src/rust/dto/credits.dart';
import 'package:kolektaku/src/rust/dto/profile.dart';

import '../../support/screen_harness.dart';
import 'profile_support.dart';

Future<ScreenHarness> _open(
  WidgetTester tester,
  ProfileKindDto kind,
  List<AppearanceDto> works, {
  VoiceActorDto? voice,
  Size size = const Size(390, 844),
}) async {
  final harness = ScreenHarness();
  harness.catalog.profileResult = ProfileDto(
    id: BigInt.from(5),
    name: 'Nama',
    description: '',
    facts: const [],
    links: const [],
    appearances: works,
    voice: voice,
  );
  await harness.pump(
    tester,
    ProfileScreen(
      request: ProfileRequest(kind: kind, id: BigInt.from(5), name: 'Nama'),
    ),
    size: size,
  );
  return harness;
}

void main() {
  testWidgets('voiced characters and other work get their own board', (
    tester,
  ) async {
    await _open(tester, ProfileKindDto.staff, [
      work(1, voiced: [voicedBy(1, 'Mayoi')]),
      work(2, credit: 'Director'),
    ]);
    expect(find.text('Mengisi suara'), findsOneWidget);
    expect(find.text('Di balik layar'), findsOneWidget);
    expect(find.text('Sutradara'), findsOneWidget);
  });

  testWidgets('the name opens the character and the title its page', (
    tester,
  ) async {
    final harness = await _open(tester, ProfileKindDto.staff, [
      work(1, voiced: [voicedBy(9, 'Mayoi')]),
    ]);
    await tester.tap(find.text('Mayoi'));
    await tester.pumpAndSettle();
    final visit = harness.visits.single;
    expect(visit.path, Routes.profile);
    final request = visit.extra! as ProfileRequest;
    expect(request.kind, ProfileKindDto.character);
    expect(request.id, BigInt.from(9));
  });

  testWidgets('the title under a voiced character opens the title', (
    tester,
  ) async {
    final harness = await _open(tester, ProfileKindDto.staff, [
      work(7, voiced: [voicedBy(9, 'Mayoi')]),
    ]);
    await tester.tap(find.text('Judul 7'));
    await tester.pumpAndSettle();
    final detail = harness.visits.single.extra! as DetailRequest;
    expect(detail.reference.id, BigInt.from(7));
  });

  testWidgets('a character leads to who voices it', (tester) async {
    final harness = await _open(
      tester,
      ProfileKindDto.character,
      [work(1)],
      voice: VoiceActorDto(
        id: BigInt.from(105),
        name: 'Akari Kitou',
        language: 'Japanese',
      ),
    );
    expect(find.text('Pengisi suara, bahasa Jepang'), findsOneWidget);
    await tester.tap(find.text('Akari Kitou'));
    await tester.pumpAndSettle();
    final request = harness.visits.single.extra! as ProfileRequest;
    expect(request.kind, ProfileKindDto.staff);
    expect(request.id, BigInt.from(105));
  });

  testWidgets('only a roomy window shows the best known titles', (
    tester,
  ) async {
    final works = [for (var id = 1; id < 6; id++) work(id, banner: '$id')];
    await _open(tester, ProfileKindDto.staff, works);
    expect(find.text('Paling dikenal'), findsNothing);
    await _open(
      tester,
      ProfileKindDto.staff,
      works,
      size: const Size(1440, 900),
    );
    expect(find.text('Paling dikenal'), findsOneWidget);
  });
}
