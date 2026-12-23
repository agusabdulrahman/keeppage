import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:purchases_ui_flutter/purchases_ui_flutter.dart';

import '../app/env.dart';

/// Entitlement that unlocks Pro. Must match the entitlement identifier in the
/// RevenueCat dashboard (attached to the lifetime, yearly and monthly products).
const String kProEntitlement = 'keeppages_pro';

/// Subscriptions through RevenueCat: Pro status, paywall, Customer Center.
///
/// Only active on Android and iOS with [Env.subscriptionsEnabled] and a
/// RevenueCat key; otherwise every call is a no-op and [isPro] is false.
class SubscriptionService extends ChangeNotifier {
  CustomerInfo? _info;
  bool _started = false;
  String? _userId;

  bool get isSupported =>
      !kIsWeb &&
      Env.subscriptionsEnabled &&
      Env.hasRevenueCat &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// True while the Pro entitlement is active (subscription or lifetime).
  bool get isPro => _info?.entitlements.active[kProEntitlement] != null;

  /// Expiry of the active subscription; null for lifetime or when not Pro.
  String? get proExpiresAt =>
      _info?.entitlements.active[kProEntitlement]?.expirationDate;

  /// Configures the SDK once and starts listening for customer info changes.
  Future<void> start() async {
    if (!isSupported || _started) return;
    _started = true;
    try {
      if (kDebugMode) await Purchases.setLogLevel(LogLevel.debug);
      await Purchases.configure(PurchasesConfiguration(Env.revenueCatApiKey));
      Purchases.addCustomerInfoUpdateListener(_onInfo);
      await refresh();
    } on Exception catch (e) {
      _started = false;
      debugPrint('RevenueCat start failed: $e');
    }
  }

  void _onInfo(CustomerInfo info) {
    _info = info;
    notifyListeners();
  }

  Future<void> refresh() async {
    if (!_started) return;
    try {
      _onInfo(await Purchases.getCustomerInfo());
    } on Exception catch (e) {
      debugPrint('RevenueCat getCustomerInfo failed: $e');
    }
  }

  /// Ties purchases to the signed-in account (Supabase user id) so Pro follows
  /// the user across devices; null signs out and returns to an anonymous id.
  Future<void> syncUser(String? userId) async {
    if (!_started || userId == _userId) return;
    _userId = userId;
    try {
      final info = userId == null
          ? await Purchases.logOut()
          : (await Purchases.logIn(userId)).customerInfo;
      _onInfo(info);
    } on Exception catch (e) {
      debugPrint('RevenueCat user sync failed: $e');
    }
  }

  /// Shows the dashboard paywall. Returns true when the user ends up Pro.
  Future<bool> presentPaywall() async {
    if (!_started) return false;
    try {
      final result = await RevenueCatUI.presentPaywallIfNeeded(
        kProEntitlement,
        displayCloseButton: true,
      );
      await refresh();
      return isPro ||
          result == PaywallResult.purchased ||
          result == PaywallResult.restored;
    } on Exception catch (e) {
      debugPrint('RevenueCat paywall failed: $e');
      return false;
    }
  }

  /// Opens Customer Center: manage or cancel the subscription, restore, refund.
  Future<void> presentCustomerCenter() async {
    if (!_started) return;
    try {
      await RevenueCatUI.presentCustomerCenter();
      await refresh();
    } on Exception catch (e) {
      debugPrint('RevenueCat customer center failed: $e');
    }
  }

  Future<bool> restore() async {
    if (!_started) return false;
    try {
      _onInfo(await Purchases.restorePurchases());
      return isPro;
    } on Exception catch (e) {
      debugPrint('RevenueCat restore failed: $e');
      return false;
    }
  }

  @override
  void dispose() {
    if (_started) Purchases.removeCustomerInfoUpdateListener(_onInfo);
    super.dispose();
  }
}
