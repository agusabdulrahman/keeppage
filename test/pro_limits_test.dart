import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/app/app_shell.dart';
import 'package:pustakadrive/app/pro_limits.dart';
import 'package:pustakadrive/app/theme.dart';
import 'package:pustakadrive/data/library_controller.dart';
import 'package:pustakadrive/data/models.dart';
import 'package:pustakadrive/data/subscription_service.dart';

class _FakeSubscription extends SubscriptionService {
  _FakeSubscription({this.pro = false});

  final bool pro;
  int paywalls = 0;

  @override
  bool get isSupported => true;

  @override
  bool get isPro => pro;

  @override
  Future<void> start() async {}

  @override
  Future<bool> presentPaywall() async {
    paywalls++;
    return false;
  }
}

Future<void> _pump(
  WidgetTester tester,
  SubscriptionService subs,
  LibraryController controller,
) async {
  tester.view.physicalSize = const Size(393, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: AppShell(controller: controller, subscription: subs),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => AppFonts.useGoogleFonts = false);

  testWidgets('statistics are locked for free accounts', (tester) async {
    final subs = _FakeSubscription();
    await _pump(tester, subs, LibraryController());

    await tester.tap(find.byKey(const Key('nav-statistik')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('stats-heatmap')), findsNothing);

    await tester.tap(find.byKey(const Key('pro-locked-upgrade')));
    expect(subs.paywalls, 1);
  });

  testWidgets('Pro sees the statistics', (tester) async {
    await _pump(tester, _FakeSubscription(pro: true), LibraryController());

    await tester.tap(find.byKey(const Key('nav-statistik')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('stats-heatmap')), findsOneWidget);
  });

  test('a third book cannot be started while two are active', () {
    final books = LibraryController().books;
    final active = books.where(isActiveBook).toList();
    final other = books.firstWhere((b) => !isActiveBook(b));
    final two = <Book>[...active.take(2), other];

    expect(canOpenWithoutPro(other, two), isFalse);
    expect(canOpenWithoutPro(active.first, two), isTrue);
    expect(canOpenWithoutPro(other, [active.first, other]), isTrue);
  });
}
