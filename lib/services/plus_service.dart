import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// Dibs Plus and the one-time supporter purchase, sold through RevenueCat.
///
/// The keys come from `--dart-define`. Without them nothing about payments
/// appears in the app and RevenueCat is never contacted.
class PlusService extends ChangeNotifier {
  static PlusService instance = PlusService();

  static const _iosKey = String.fromEnvironment('REVENUECAT_IOS_KEY');
  static const _androidKey = String.fromEnvironment('REVENUECAT_ANDROID_KEY');
  static const _aiEndpoint = String.fromEnvironment('AI_ENDPOINT');

  static const entitlement = 'plus';
  static const supporterPackage = 'supporter';

  bool _ready = false;
  CustomerInfo? _customer;

  /// Whether anything can be bought in this build.
  bool get available => _ready;

  /// Plus only pays for the AI, so it needs the server too.
  bool get hasAi => available && _aiEndpoint.isNotEmpty;

  Uri get aiEndpoint => Uri.parse(_aiEndpoint);

  bool get isActive =>
      _customer?.entitlements.active.containsKey(entitlement) ?? false;

  /// The random ID that RevenueCat gave this install.
  Future<String> get userId => Purchases.appUserID;

  Future<void> initialize() async {
    final key = Platform.isIOS
        ? _iosKey
        : Platform.isAndroid
        ? _androidKey
        : '';
    if (key.isEmpty) return;
    try {
      await Purchases.configure(PurchasesConfiguration(key));
      Purchases.addCustomerInfoUpdateListener(_update);
      _ready = true;
      notifyListeners();
      _update(await Purchases.getCustomerInfo());
    } on PlatformException catch (e) {
      // Offline, or no store on this phone. The rest of the app still works.
      debugPrint('RevenueCat: ${e.code}');
    }
  }

  void _update(CustomerInfo customer) {
    _customer = customer;
    notifyListeners();
  }

  /// What is for sale, with prices from the store.
  Future<({Package? yearly, Package? monthly, Package? supporter})>
  offers() async {
    final offering = (await Purchases.getOfferings()).current;
    return (
      yearly: offering?.annual,
      monthly: offering?.monthly,
      supporter: offering?.getPackage(supporterPackage),
    );
  }

  /// False when the person changed their mind.
  Future<bool> buy(Package package) async {
    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      _update(result.customerInfo);
      return true;
    } on PlatformException catch (e) {
      if (PurchasesErrorHelper.getErrorCode(e) ==
          PurchasesErrorCode.purchaseCancelledError) {
        return false;
      }
      rethrow;
    }
  }

  /// Whether an earlier subscription was found.
  Future<bool> restore() async {
    _update(await Purchases.restorePurchases());
    return isActive;
  }
}
