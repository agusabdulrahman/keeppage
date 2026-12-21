import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/main.dart';

void main() {
  testWidgets('App starts and shows the home text', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MainApp());

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Hello World!'), findsOneWidget);
  });
}
