import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/main.dart';

Future<void> pumpAt(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const KeeppageApp());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('narrow screen uses the mobile layout with bottom nav', (
    tester,
  ) async {
    await pumpAt(tester, const Size(393, 844));

    expect(find.byKey(const Key('layout-mobile')), findsOneWidget);
    expect(find.byKey(const Key('sidebar')), findsNothing);
    expect(find.text('Lanjut Baca'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav-statistik')));
    await tester.pumpAndSettle();
    expect(find.text('Heatmap 9 Minggu'), findsOneWidget);
  });

  testWidgets('profil tab shows the account without storage sizes', (
    tester,
  ) async {
    await pumpAt(tester, const Size(393, 844));

    await tester.tap(find.byKey(const Key('nav-drive')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-account')), findsOneWidget);
    expect(find.text('Raka Aditya'), findsOneWidget);
    expect(find.byKey(const Key('drive-manage')), findsOneWidget);
    expect(find.byKey(const Key('export-notes')), findsOneWidget);
    expect(find.textContaining('15 GB'), findsNothing);
  });

  testWidgets('wide screen uses the web layout with sidebar', (tester) async {
    await pumpAt(tester, const Size(1440, 900));

    expect(find.byKey(const Key('layout-web')), findsOneWidget);
    expect(find.byKey(const Key('sidebar')), findsOneWidget);
    // Web shows two "continue reading" cards side by side.
    expect(find.text('Lanjut Baca'), findsNWidgets(2));
  });

  testWidgets('drive picker adds a book to the library', (tester) async {
    await pumpAt(tester, const Size(393, 844));

    expect(find.byIcon(Icons.add), findsNothing);
    await tester.tap(find.byKey(const Key('nav-perpustakaan')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('library-import')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('drive-picker')), findsOneWidget);

    await tester.tap(find.byKey(const Key('picker-add-bk-new-1')));
    await tester.pump();
    expect(find.text('Added'), findsOneWidget);
  });

  testWidgets('reader opens a book and turns pages', (tester) async {
    await pumpAt(tester, const Size(393, 844));

    await tester.tap(find.byKey(const Key('continue-bk-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reader-view')), findsOneWidget);
    expect(find.text('Hal 225 / 346 · 65%'), findsOneWidget);

    await tester.tap(find.byKey(const Key('reader-next')));
    await tester.pump();
    expect(find.text('Hal 230 / 346 · 66%'), findsOneWidget);
  });
}
