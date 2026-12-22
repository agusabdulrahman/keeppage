import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/data/subscription_service.dart';

void main() {
  test('without a RevenueCat key the service is inert and not Pro', () async {
    final subs = SubscriptionService();
    expect(subs.isSupported, isFalse);
    await subs.start();
    await subs.syncUser('user-1');
    expect(subs.isPro, isFalse);
    expect(await subs.presentPaywall(), isFalse);
    expect(await subs.restore(), isFalse);
    await subs.presentCustomerCenter();
    subs.dispose();
  });
}
