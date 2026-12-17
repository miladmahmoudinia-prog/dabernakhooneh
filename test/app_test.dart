import 'package:dabernakhooneh/main.dart';
import 'package:dabernakhooneh/models/player_profile.dart';
import 'package:dabernakhooneh/models/room_tier.dart';
import 'package:dabernakhooneh/screens/game_screen.dart';
import 'package:dabernakhooneh/services/storage_service.dart';
import 'package:dabernakhooneh/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('Vazirmatn')
          ..addFont(rootBundle.load('assets/fonts/Vazirmatn.ttf')))
        .load();
  });
  Future<void> start(WidgetTester t, {Size size = const Size(320, 568)}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(const DabernaKhoonehApp());
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, String label) async {
    final finder = find.text(label);
    await t.ensureVisible(finder);
    await t.tap(finder);
    await t.pumpAndSettle();
  }

  testWidgets('small phone tabs, daily reward, shop wallet and locked payments',
      (t) async {
    await start(t);
    await tap(t, 'لیگ');
    await t.fling(find.byType(ListView), const Offset(0, -700), 1200);
    await t.pumpAndSettle();
    await tap(t, 'جایزه‌ها');
    await tap(t, 'دریافت هدیه امروز');
    await tap(t, 'باشه');
    expect((await StorageService.loadProfile()).coins, 570);
    await tap(t, 'فروشگاه');
    expect(find.textContaining('۵۷۰'), findsOneWidget);
    expect(find.textContaining('خرید ریالی در این نسخه'), findsOneWidget);
    await t.fling(find.byType(ListView), const Offset(0, -700), 1200);
    await t.pumpAndSettle();
    await tap(t, '۱۰ الماس');
    expect((await StorageService.loadProfile()).gems, 6);
    await tap(t, 'خانه');
    expect(t.takeException(), isNull);
  });
  testWidgets('cancel before start refunds, bots finish, lobby keeps result',
      (t) async {
    await start(t, size: const Size(360, 720));
    await tap(t, 'دورهمی');
    await t.tap(find.text('شروع با ۵۰ سکه'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect((await StorageService.loadProfile()).coins, 500);
    await tap(t, 'دورهمی');
    await tap(t, '۴ کارت');
    await t.tap(find.text('شروع با ۲۰۰ سکه'));
    await t.pump();
    await t.pump(const Duration(seconds: 3));
    await t.pump(const Duration(milliseconds: 500));
    expect((await StorageService.loadProfile()).coins, 300);
    expect(find.byType(GameScreen), findsOneWidget);
    await t.tap(find.text('خودکار • ۱ الماس'));
    await t.pump(const Duration(milliseconds: 250));
    await t.tap(find.text('شانسی • ۲ الماس'));
    await t.pump(const Duration(milliseconds: 250));
    expect((await StorageService.loadProfile()).gems, 12);
    await t.pump(const Duration(minutes: 5));
    await t.pumpAndSettle();
    expect(find.text('بازگشت به لابی'), findsOneWidget);
    await tap(t, 'بازگشت به لابی');
    expect(find.text('مرحله ۲ از ۶'), findsOneWidget);
    final saved = await StorageService.loadProfile();
    expect(
        [saved.weeklyScore, saved.gamesPlayed, saved.dailyGames], [20, 1, 1]);
  });
  testWidgets('four cards and ninety calls without a claim still close once',
      (t) async {
    await start(t);
    final writes = <PlayerProfile>[];
    await t.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: GameScreen(
            onSave: (p) async {
              writes.add(p);
            },
            profile: PlayerProfile.initial(),
            room: RoomTier.royal,
            cardCount: 4,
            bots: const [])));
    await t.pump(const Duration(seconds: 14));
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(minutes: 4));
    await t.pumpAndSettle();
    expect(writes.single.weeklyScore, 60);
    expect(find.textContaining('هر ۹۰ مهره'), findsOneWidget);
  });
  testWidgets(
      'small phone stage map, locked table and swipe keep the current table',
      (t) async {
    await start(t);
    await tap(t, 'مرحله ۱ از ۶');
    expect(find.text('مسیر حیاط انار'), findsOneWidget);
    await tap(t, 'بازگشت به میز');
    await t.tap(find.byTooltip('میز بعدی'));
    await t.pumpAndSettle();
    expect(find.text('باز شدن در سطح ۳'), findsOneWidget);
    await tap(t, 'پاتوق');
    expect(find.textContaining('با بازی در میزهای قبلی'), findsOneWidget);
    expect((await StorageService.loadProfile()).coins, 500);
    await t.fling(find.byType(PageView), const Offset(260, 0), 1200);
    await t.pumpAndSettle();
    expect(find.text('شاه‌نشین'), findsOneWidget);
    await tap(t, 'لیگ');
    await tap(t, 'خانه');
    expect(find.text('شاه‌نشین'), findsOneWidget);
    await t.tap(find.byTooltip('میز قبلی'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('میز قبلی'));
    await t.pumpAndSettle();
    await tap(t, 'دورهمی');
    await tap(t, '۴ کارت');
    expect(find.text('شروع با ۲۰۰ سکه'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
