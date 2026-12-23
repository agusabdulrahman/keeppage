import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/widgets/add_book_sheet.dart';

void main() {
  Future<List<String>> tapOption(WidgetTester tester, Key option) async {
    final calls = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showAddBookSheet(
              context,
              onUpload: () => calls.add('upload'),
              onPickFromDrive: () => calls.add('drive'),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('add-book-sheet')), findsOneWidget);
    await tester.tap(find.byKey(option));
    await tester.pumpAndSettle();
    // The sheet closes and the choice runs right away (same tap).
    expect(find.byKey(const Key('add-book-sheet')), findsNothing);
    return calls;
  }

  testWidgets('iOS warns about cross-site tracking', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showAddBookSheet(
              context,
              isIos: true,
              onUpload: () {},
              onPickFromDrive: () {},
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.textContaining('(disarankan)'), findsOneWidget);
    expect(find.textContaining('pelacakan lintas situs'), findsOneWidget);
  });

  testWidgets('upload option calls onUpload', (tester) async {
    expect(await tapOption(tester, const Key('add-upload-device')), ['upload']);
  });

  testWidgets('Drive option calls onPickFromDrive', (tester) async {
    expect(await tapOption(tester, const Key('add-pick-drive')), ['drive']);
  });
}
