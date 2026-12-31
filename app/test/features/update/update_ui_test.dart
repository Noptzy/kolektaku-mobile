import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/update/update_labels.dart';

import '../../support/fake_update.dart';
import 'update_ui_support.dart';

void main() {
  group('launch', () {
    testWidgets('no update leaves the app alone', (tester) async {
      final rig = Rig();
      await rig.host(tester);
      expect(find.text('isi aplikasi'), findsOneWidget);
      expect(find.byKey(const Key('update-status')), findsNothing);
      expect(find.byKey(const Key('required-update')), findsNothing);
    });

    testWidgets('an update opens a sheet with the notes and a download', (
      tester,
    ) async {
      final rig = Rig();
      rig.gateway.offer = offerOf(
        version: '2.1.0',
        notes: 'Pemutar lebih lancar.',
      );
      await rig.host(tester);
      expect(find.text('Pembaruan 2.1.0'), findsOneWidget);
      expect(find.text('Pemutar lebih lancar.'), findsOneWidget);
      expect(find.byKey(const Key('update-download')), findsOneWidget);
      expect(find.text('Unduh · 4,0 MB'), findsOneWidget);
    });

    testWidgets('later closes the sheet and the app stays usable', (
      tester,
    ) async {
      final rig = Rig();
      rig.gateway.offer = offerOf();
      await rig.host(tester);
      await tester.tap(find.byKey(const Key('update-later')));
      await tester.pumpAndSettle();
      expect(find.text('Pembaruan 2.1.0'), findsNothing);
      expect(find.text('isi aplikasi'), findsOneWidget);
      expect(rig.gateway.downloads, isEmpty);
    });

    testWidgets('a failing check on launch says nothing', (tester) async {
      final rig = Rig();
      rig.gateway.checkError = StateError('offline');
      await rig.host(tester);
      expect(find.text('isi aplikasi'), findsOneWidget);
      expect(find.byKey(const Key('update-status')), findsNothing);
    });

    testWidgets('every launch asks the release page', (tester) async {
      final rig = Rig();
      await rig.host(tester);
      expect(rig.gateway.checks, hasLength(1));
    });
  });

  group('required update', () {
    testWidgets('blocks the app until it is updated', (tester) async {
      final rig = Rig();
      rig.gateway.offer = offerOf(required: true);
      await rig.host(tester);
      expect(find.byKey(const Key('required-update')), findsOneWidget);
      expect(find.text('Perlu diperbarui'), findsOneWidget);
      expect(find.byKey(const Key('update-download')), findsOneWidget);
      expect(find.byKey(const Key('update-later')), findsNothing);
    });

    testWidgets('the gate walks through download and install', (tester) async {
      final rig = Rig();
      rig.gateway.offer = offerOf(required: true);
      rig.gateway.events = [progressOf(4, 4, path: '/cache/k.apk')];
      await rig.host(tester);
      await tester.tap(find.byKey(const Key('update-download')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('update-install')), findsOneWidget);
      await tester.tap(find.byKey(const Key('update-install')));
      await tester.pumpAndSettle();
      expect(rig.installer.installed, ['/cache/k.apk']);
    });
  });

  group('release notes sheet', () {
    final button = find.byKey(const Key('release-update'));

    Future<void> press(WidgetTester tester) async {
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    testWidgets('the old update address opens it with a check button', (
      tester,
    ) async {
      final rig = Rig();
      await rig.page(tester);
      expect(find.text('Catatan rilis'), findsOneWidget);
      expect(find.text('Cek versi baru'), findsOneWidget);
      expect(find.byKey(const Key('release-status')), findsNothing);
    });

    testWidgets('a manual check with nothing new says so', (tester) async {
      final rig = Rig();
      await rig.page(tester);
      await press(tester);
      expect(
        find.text('Kolektaku sudah versi terbaru (2.0.0).'),
        findsOneWidget,
      );
    });

    testWidgets('a manual check that fails shows a calm message', (
      tester,
    ) async {
      final rig = Rig();
      rig.gateway.checkError = StateError('offline');
      await rig.page(tester);
      await press(tester);
      expect(find.textContaining('belum berhasil'), findsOneWidget);
      expect(find.textContaining('offline'), findsNothing);
      expect(find.text('Cek versi baru'), findsOneWidget);
    });

    testWidgets('an offer shows its notes and then the retry after a break', (
      tester,
    ) async {
      final rig = Rig();
      rig.gateway.offer = offerOf(notes: 'Banyak perbaikan.');
      rig.gateway.events = [progressOf(1, 4)];
      rig.gateway.downloadError = StateError('cut');
      await rig.page(tester);
      await press(tester);
      expect(find.text('Versi 2.1.0 tersedia.'), findsOneWidget);
      expect(find.text('Banyak perbaikan.'), findsOneWidget);
      expect(find.text('Unduh'), findsOneWidget);
      await press(tester);
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(find.textContaining('belum berhasil'), findsOneWidget);
    });

    testWidgets('a finished download can be installed from here', (
      tester,
    ) async {
      final rig = Rig();
      rig.gateway.offer = offerOf();
      rig.gateway.events = [progressOf(4, 4, path: '/cache/k.apk')];
      await rig.page(tester);
      await press(tester);
      await press(tester);
      expect(find.text('Pasang'), findsOneWidget);
      await press(tester);
      expect(rig.installer.installed, ['/cache/k.apk']);
    });
  });

  group('labels', () {
    test('sizes and percentages read naturally', () {
      expect(megabytes(1536 * 1024), '1,5 MB');
      expect(percentLabel(0.456), '46%');
      expect(percentLabel(null), '');
    });
  });
}
