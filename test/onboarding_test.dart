import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/app/theme.dart';
import 'package:pustakadrive/pages/login_page.dart';
import 'package:pustakadrive/pages/onboarding_page.dart';

void main() {
  setUpAll(() => AppFonts.useGoogleFonts = false);

  testWidgets('onboarding walks three slides, then finishes', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(home: OnboardingPage(onDone: () => done++)),
    );
    expect(find.text('Lanjut'), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text('Mulai Sekarang'), findsOneWidget);
    expect(done, 0);

    await tester.tap(find.byKey(const Key('onboarding-next')));
    expect(done, 1);
  });

  testWidgets('onboarding can be skipped', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(home: OnboardingPage(onDone: () => done++)),
    );
    await tester.tap(find.byKey(const Key('onboarding-skip')));
    expect(done, 1);
  });

  testWidgets('login offers Google and the demo shelf', (tester) async {
    var google = 0;
    var explore = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(
          onGoogle: () async => google++,
          onExplore: () => explore++,
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('login-google')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('login-explore')));
    expect(google, 1);
    expect(explore, 1);
    expect(find.byKey(const Key('link-privacy')), findsOneWidget);
  });
}
