import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dabernakhooneh/services/bazaar_service.dart';
import 'package:dabernakhooneh/models/player_profile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('ir.cafebazaar.flutter_poolakey');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final events = <String>[];
  var failSave = false, cancel = false;
  var inventory = <Map<String, Object>>[];
  Map<String, Object> receipt(Product item) => {
        'orderId': 'id',
        'purchaseToken': 'token-${item.id}',
        'payload': '',
        'packageName': BazaarService.package,
        'purchaseState': 'PURCHASED',
        'purchaseTime': 1234,
        'productId': item.id,
        'originalJson': '{}',
        'dataSignature': 'signed'
      };
  final service = BazaarService();
  var p = PlayerProfile.initial();
  Future<void> persist(PlayerProfile next) async {
    events.add('save');
    if (failSave) throw StateError('Storage offline');
    p = next;
  }

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    messenger.setMockMethodCallHandler(channel, (call) async {
      events.add(call.method);
      switch (call.method) {
        case 'connect':
          expect(call.arguments['in_app_billing_key'], 'isolated-test-key');
          await messenger.handlePlatformMessage(
              channel.name,
              const StandardMethodCodec()
                  .encodeMethodCall(const MethodCall('connectionSucceed')),
              (_) {});
          return null;
        case 'disconnect':
          return null;
        case 'get_all_purchased_products':
          return inventory;
        case 'purchase':
          if (cancel) throw PlatformException(code: 'PURCHASE_CANCELLED');
          return receipt(Product.bronze);
        case 'consume':
          return true;
        case 'get_in_app_sku_details':
          return [
            {
              'sku': Product.bronze.id,
              'type': 'inapp',
              'price': '۲۰۰ ریال',
              'title': 'برنزی',
              'description': 'تست'
            }
          ];
        default:
          throw StateError('unexpected');
      }
    });
  });
  tearDown(() async {
    await service.close();
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });
  test(
      'cancel never credits, storage failure never consumes, replay only retries consume',
      () async {
    expect((await service.prices())[Product.bronze.id], '۲۰۰ ریال');
    cancel = true;
    await expectLater(service.buy(p, Product.bronze, persist),
        throwsA(isA<PlatformException>()));
    expect(p.coins, 500);
    cancel = false;
    failSave = true;
    await expectLater(
        service.buy(p, Product.bronze, persist), throwsStateError);
    expect(events, isNot(contains('consume')));
    failSave = false;
    events.clear();
    await service.buy(p, Product.bronze, persist);
    expect(events, ['purchase', 'save', 'consume']);
    expect(p.coins, 1500);
    inventory = [receipt(Product.bronze), receipt(Product.club)];
    events.clear();
    await service.restore(p, persist);
    expect(events, ['get_all_purchased_products', 'consume', 'save']);
    expect(p.coins, 1500);
    expect(p.club, true);
    inventory = [];
    await service.restore(p, persist);
    expect(p.club, false);
    expect(p.activeFrame, 'classic');
  });
}
