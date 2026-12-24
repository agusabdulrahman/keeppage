import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/widgets/delete_account.dart';

Future<void> _open(WidgetTester tester, Future<void> Function() delete) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => deleteAccountFlow(context, delete),
            child: const Text('buka'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('buka'));
  await tester.pumpAndSettle();
}

Future<void> _confirm(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('delete-account-confirm')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('cancel keeps the account', (tester) async {
    var calls = 0;
    await _open(tester, () async => calls++);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(calls, 0);
  });

  testWidgets('confirm deletes once and says so', (tester) async {
    var calls = 0;
    await _open(tester, () async => calls++);
    await _confirm(tester);

    expect(calls, 1);
    expect(find.text('Akun dihapus'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('a failure is reported and the spinner closes', (tester) async {
    await _open(tester, () async => throw Exception('server'));
    await _confirm(tester);

    expect(find.text('Gagal menghapus akun. Coba lagi.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
