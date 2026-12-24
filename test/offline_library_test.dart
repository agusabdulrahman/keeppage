import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pustakadrive/app/app_shell.dart';
import 'package:pustakadrive/data/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  var online = false;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://example.supabase.co',
      publishableKey: 'test',
      httpClient: MockClient((request) async {
        if (!online) throw http.ClientException('offline', request.url);
        return http.Response(
          '[]',
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        detectSessionInUri: false,
        autoRefreshToken: false,
      ),
    );
  });

  testWidgets('offline start shows a retry, not an empty shelf', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final auth = AuthService()
      ..user = const AppUser(id: 'u1', email: 'a@b.c', name: 'A');

    await tester.pumpWidget(MaterialApp(home: AppShell(auth: auth)));
    // The client retries a failed request a few times before giving up.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(seconds: 1));
    }

    expect(find.byKey(const Key('library-error')), findsOneWidget);
    expect(find.text('Tidak bisa terhubung'), findsOneWidget);
    expect(find.byKey(const Key('shelf-empty')), findsNothing);
    expect(find.textContaining('Exception'), findsNothing);

    online = true;
    await tester.tap(find.byKey(const Key('library-retry')));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }

    expect(find.byKey(const Key('library-error')), findsNothing);
    expect(find.byKey(const Key('shelf-empty')), findsOneWidget);
  });
}
