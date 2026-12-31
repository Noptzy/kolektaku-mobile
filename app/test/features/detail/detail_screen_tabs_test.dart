import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/profile/profile_request.dart';
import 'package:kolektaku/src/rust/dto/credits.dart';
import 'package:kolektaku/src/rust/dto/profile.dart';

import 'detail_opening.dart';
import 'detail_support.dart';

void main() {
  group('cast', () {
    testWidgets('characters list the cast with the voice actor', (
      tester,
    ) async {
      await open(
        tester,
        view: catalogView(
          head: detail(
            characters: [
              CharacterDto(
                id: BigInt.one,
                name: 'Mitsuha',
                role: 'MAIN',
                voiceActors: [
                  VoiceActorDto(
                    id: BigInt.two,
                    name: 'Mone',
                    language: 'Japanese',
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      await scrollTo(tester, find.text('Mitsuha'));
      expect(find.text('Karakter dan pengisi suara'), findsOneWidget);
      expect(find.text('Mone'), findsOneWidget);
    });
    testWidgets('tapping the character opens its profile', (tester) async {
      final opened = await open(
        tester,
        view: catalogView(
          head: detail(
            characters: [
              CharacterDto(
                id: BigInt.from(11),
                name: 'Mitsuha',
                role: 'MAIN',
                imageUrl: 'https://img.test/m.jpg',
                voiceActors: [
                  VoiceActorDto(
                    id: BigInt.from(22),
                    name: 'Mone',
                    language: 'Japanese',
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      await scrollTo(tester, find.text('Mitsuha'));
      await tester.tap(find.byKey(Key('character-${BigInt.from(11)}')));
      await tester.pumpAndSettle();
      final visit = opened.harness.visits.last;
      expect(visit.path, Routes.profile);
      final request = visit.extra! as ProfileRequest;
      expect(request.kind, ProfileKindDto.character);
      expect(request.id, BigInt.from(11));
      expect(request.name, 'Mitsuha');
      expect(request.imageUrl, 'https://img.test/m.jpg');
    });
    testWidgets('the voice actor side opens the staff profile', (tester) async {
      final opened = await open(
        tester,
        view: catalogView(
          head: detail(
            characters: [
              CharacterDto(
                id: BigInt.from(11),
                name: 'Mitsuha',
                role: 'MAIN',
                voiceActors: [
                  VoiceActorDto(
                    id: BigInt.from(22),
                    name: 'Mone',
                    imageUrl: 'https://img.test/v.jpg',
                    language: 'Japanese',
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      await scrollTo(tester, find.text('Mitsuha'));
      await tester.tap(find.byKey(const Key('voice-11-22')));
      await tester.pumpAndSettle();
      final request = opened.harness.visits.last.extra! as ProfileRequest;
      expect(request.kind, ProfileKindDto.staff);
      expect(request.id, BigInt.from(22));
      expect(request.imageUrl, 'https://img.test/v.jpg');
    });
  });
}
