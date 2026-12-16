import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_poolakey/flutter_poolakey.dart';
import '../models/player_profile.dart';

enum Product {
  club('dk_club_forever', 0, 'باشگاه دبرناخونه'),
  bronze('dk_coins_1000', 1000, 'بسته برنزی'),
  gold('dk_coins_5000', 5000, 'بسته طلایی'),
  royal('dk_coins_15000', 15000, 'بسته شاه‌نشین');

  const Product(this.id, this.coins, this.title);
  final String id, title;
  final int coins;
}

class BazaarService {
  static const key = String.fromEnvironment('BAZAAR_PUBLIC_KEY');
  static const package = 'ir.dabernakhooneh.dabernakhooneh';
  static bool get enabled =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      key.trim().isNotEmpty;
  bool _connected = false;
  bool _attempted = false;
  static const _timeout = Duration(seconds: 12);

  Future<void> connect() async {
    if (!enabled) throw StateError('Bazaar unavailable');
    if (_connected) return;
    if (_attempted) await close();
    _attempted = true;
    final result = Completer<bool>();
    void done(bool ok) {
      _connected = ok;
      if (!result.isCompleted) result.complete(ok);
    }

    // The native plugin signals readiness through callbacks only.
    unawaited(FlutterPoolakey.connect(key.trim(),
        onSucceed: () => done(true),
        onDisconnected: () => done(false),
        onFailed: () => done(false)).catchError((Object _) => done(false)));
    if (!await result.future.timeout(_timeout)) {
      throw StateError('Bazaar disconnected');
    }
  }

  Future<void> close() async {
    if (!_attempted) return;
    _connected = false;
    _attempted = false;
    try {
      await FlutterPoolakey.disconnect().timeout(_timeout);
    } catch (_) {}
  }

  Future<Map<String, String>> prices() async {
    await connect();
    final list = await FlutterPoolakey.getInAppSkuDetails(
            Product.values.map((e) => e.id).toList())
        .timeout(_timeout);
    return {
      for (final sku in list)
        if (sku.price.trim().isNotEmpty) sku.sku: sku.price
    };
  }

  static bool valid(PurchaseInfo receipt, Product product) =>
      receipt.productId == product.id &&
      receipt.packageName == package &&
      receipt.purchaseState == PurchaseState.PURCHASED &&
      receipt.purchaseToken.trim().isNotEmpty &&
      receipt.originalJson.isNotEmpty &&
      receipt.dataSignature.isNotEmpty;

  // Only process receipts returned by the RSA-enabled native client.
  static PlayerProfile apply(
      PlayerProfile p, Product product, PurchaseInfo receipt) {
    if (!valid(receipt, product)) throw StateError('Invalid receipt');
    if (product == Product.club) {
      return p.club ? p : p.copyWith(club: true, activeFrame: 'club');
    }
    final digest =
        sha256.convert(utf8.encode(receipt.purchaseToken)).toString();
    if (p.receipts.contains(digest)) return p;
    return p.copyWith(
        coins: p.coins + product.coins, receipts: [...p.receipts, digest]);
  }

  Future<PlayerProfile> _deliver(PlayerProfile p, Product product,
      PurchaseInfo receipt, Future<void> Function(PlayerProfile) save) async {
    final updated = apply(p, product, receipt);
    if (updated != p) await save(updated);
    if (product != Product.club) {
      // A failure leaves a pending purchase. The next sync retries consumption
      // without crediting its saved token a second time.
      try {
        await FlutterPoolakey.consume(receipt.purchaseToken).timeout(_timeout);
      } catch (_) {}
    }
    return updated;
  }

  Future<PlayerProfile> restore(
      PlayerProfile p, Future<void> Function(PlayerProfile) save) async {
    await connect();
    final inventory =
        await FlutterPoolakey.getAllPurchasedProducts().timeout(_timeout);
    var hasClub = false;
    for (final item in inventory) {
      for (final product in Product.values) {
        if (!valid(item, product)) continue;
        if (product == Product.club) hasClub = true;
        p = await _deliver(p, product, item, save);
      }
    }
    if (!hasClub && p.club) {
      p = p.copyWith(
          club: false,
          activeFrame: p.activeFrame == 'club' ? 'classic' : p.activeFrame);
      await save(p);
    }
    return p;
  }

  Future<PlayerProfile> buy(PlayerProfile p, Product product,
      Future<void> Function(PlayerProfile) save) async {
    await connect();
    final receipt = await FlutterPoolakey.purchase(product.id)
        .timeout(const Duration(minutes: 5));
    return _deliver(p, product, receipt, save);
  }
}
