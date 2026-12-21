import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/app/theme.dart';
import 'package:pustakadrive/main.dart';
import 'package:pustakadrive/widgets/legal_links.dart';

void main() {
  setUpAll(() => AppFonts.useGoogleFonts = false);

  test('links resolve on the current origin or the public site', () {
    expect(
      LegalLinks.urlFor(
        kPrivacyPath,
        base: Uri.parse('http://localhost:3000/'),
      ),
      Uri.parse('http://localhost:3000/privacy.html'),
    );
    expect(LegalLinks.urlFor(kTermsPath).toString(), '${kWebAppUrl}terms.html');
  });

  testWidgets('web home page shows the privacy and terms links', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const PustakaDriveApp());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('link-privacy')), findsOneWidget);
    expect(find.text('Kebijakan Privasi'), findsOneWidget);
    expect(find.byKey(const Key('link-terms')), findsOneWidget);
  });
}
