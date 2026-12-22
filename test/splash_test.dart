import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/app/theme.dart';
import 'package:pustakadrive/pages/splash_page.dart';

void main() {
  setUpAll(() => AppFonts.useGoogleFonts = false);

  testWidgets('splash animates, then hands over to the app', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: SplashGate(child: Text('app'))),
    );
    expect(find.byKey(const Key('splash')), findsOneWidget);
    expect(find.text('Keeppage'), findsOneWidget);
    expect(find.text('app'), findsNothing);

    await tester.pumpAndSettle();
    expect(find.byKey(const Key('splash')), findsNothing);
    expect(find.text('app'), findsOneWidget);
  });
}
