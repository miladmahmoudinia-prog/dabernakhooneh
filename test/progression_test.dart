import 'package:dabernakhooneh/engine/card_generator.dart';
import 'package:dabernakhooneh/engine/progression.dart';
import 'package:dabernakhooneh/models/player_profile.dart';
import 'package:dabernakhooneh/models/room_tier.dart';
import 'package:dabernakhooneh/services/bazaar_service.dart';
import 'package:dabernakhooneh/services/storage_service.dart';
import 'package:flutter_poolakey/flutter_poolakey.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final saturday = DateTime(2026, 12, 12);
  final fresh = Progression.refresh(PlayerProfile.initial(), saturday);
  test('90 ball tickets retain the original layout and ranges', () {
    for (final card in CardGenerator.generateMultiple(300)) {
      expect(card.grid.length, 3);
      final numbers = card.grid.expand((r) => r).whereType<int>().toSet();
      expect(numbers.length, 15);
      for (final row in card.grid) {
        expect(row.length, 9);
        expect(row.whereType<int>().length, 5);
      }
      for (var i = 0; i < 9; i++) {
        final col = card.grid.map((r) => r[i]).whereType<int>().toList();
        expect(col, isNotEmpty);
        expect(col, orderedEquals(col.toList()..sort()));
        expect(
            col,
            everyElement(inInclusiveRange(
                i == 0 ? 1 : i * 10, i == 8 ? 90 : i * 10 + 9)));
      }
      numbers.forEach(card.markNumber);
      expect(card.isFullHouse, true);
      expect(card.hasAnyLine, true);
    }
  });
  test('seven daily gifts, no second grant, no rollback and missed day reset',
      () {
    var p = fresh;
    for (var i = 0; i < 8; i++) {
      final at = saturday.add(Duration(days: i));
      p = Progression.takeDaily(p, at);
      expect(p.streak, i % 7 + 1);
      expect(Progression.takeDaily(p, at), same(p));
      expect(Progression.takeDaily(p, at.subtract(const Duration(days: 1))),
          same(p));
    }
    expect(
        Progression.takeDaily(p, saturday.add(const Duration(days: 11))).streak,
        1);
  });
  test('entry charges once, checks card count, unlocks and funds', () {
    expect(Progression.enter(fresh, RoomTier.gathering, 4).coins, 300);
    expect(() => Progression.enter(fresh, RoomTier.gathering, 5),
        throwsStateError);
    expect(() => Progression.enter(fresh, RoomTier.royal, 1), throwsStateError);
    expect(
        () =>
            Progression.enter(fresh.copyWith(coins: 0), RoomTier.gathering, 1),
        throwsStateError);
  });
  test('practice is capped at one entry and does not advance missions', () {
    var p = fresh.copyWith(coins: 0);
    for (var i = 0; i < 4; i++) {
      p = Progression.finish(p, RoomTier.training,
          line: true, won: true, now: saturday);
    }
    expect([p.coins, p.weeklyScore, p.dailyGames, p.wins], [50, 0, 0, 0]);
  });
  test('match, level, point multiplier and daily quest reset', () {
    final p = Progression.finish(fresh.copyWith(xp: 440), RoomTier.hangout,
        line: true, won: true, now: saturday);
    expect([p.level, p.weeklyScore, p.coins, p.wins, p.dailyGames, p.gems],
        [4, 260, 1450, 1, 1, 16]);
    final q = Progression.takeQuest(p, 0);
    expect(q.coins, p.coins + 30);
    expect(Progression.takeQuest(q, 0), same(q));
    expect(Progression.takeQuest(q, 1), same(q));
    final next = Progression.refresh(q, DateTime(2026, 12, 13));
    expect([
      next.dailyWins,
      next.dailyLines,
      next.dailyGames,
      next.missionMask,
      next.weeklyScore
    ], [
      0,
      0,
      0,
      0,
      260
    ]);
  });
  test('club doubles future gift and quest coins only', () {
    final club = fresh.copyWith(club: true);
    expect(Progression.takeDaily(club, saturday).coins, 640);
    final win = Progression.finish(club, RoomTier.gathering,
        line: false, won: true, now: saturday);
    expect(win.weeklyScore, 100);
    expect(Progression.takeQuest(win, 3).coins, win.coins + 160);
    expect(Progression.takeQuest(win, 3).gems, win.gems + 2);
  });
  test('weekly milestones plus podium bank once across inactive weeks', () {
    var p = fresh.copyWith(weeklyScore: 2200);
    expect(League.at(p.weeklyScore), League.diamond);
    p = Progression.takeTier(p, League.silver);
    expect(Progression.takeTier(p, League.silver), same(p));
    final friday = Progression.refresh(p, DateTime(2026, 12, 18, 23, 59));
    expect(friday.weeklyScore, 2200);
    p = Progression.refresh(friday, DateTime(2026, 12, 19));
    expect([p.seasonCoins, p.seasonGems, p.weeklyScore, p.tierMask],
        [1170, 16, 0, 0]);
    final next = Progression.refresh(p, DateTime(2027, 1, 4));
    expect(next.seasonCoins, 1170);
    final paid = Progression.takeSeason(next);
    expect(paid.coins, 1730);
    expect(Progression.takeSeason(paid).coins, paid.coins);
  });
  test('rank uses final day and the board is deterministic', () {
    final p = fresh.copyWith(weeklyScore: 350);
    expect(Progression.board(p).first.me, true);
    expect(Progression.board(p, finalDay: true).first.me, false);
    expect(Progression.board(p), Progression.board(p));
    expect(Progression.board(p),
        Progression.board(p.copyWith(club: true, coins: 9000)));
  });
  test('existing balances and frames migrate and snapshot survives a restart',
      () async {
    SharedPreferences.setMockInitialValues({
      'player_coins': 415,
      'player_xp': 901,
      'player_unlocked_frames': ['classic', 'gold'],
      'player_last_daily': '2026-12-12'
    });
    final p = Progression.refresh(await StorageService.loadProfile(), saturday);
    expect([p.coins, p.xp, p.unlockedFrames.last], [415, 901, 'gold']);
    expect(Progression.canTakeDaily(p, saturday), false);
    final saved =
        p.copyWith(week: 123, missionMask: 7, club: true, receipts: ['abc']);
    await StorageService.saveProfile(saved);
    expect((await StorageService.loadProfile()).toJson(), saved.toJson());
  });
  test('purchase replay, mismatch, invalid state and club restore', () {
    PurchaseInfo receipt(Product product,
            {String token = 'token',
            String package = BazaarService.package,
            PurchaseState state = PurchaseState.PURCHASED}) =>
        PurchaseInfo('id', token, '', package, state, 1, product.id, 'data',
            'signature');
    const product = Product.bronze;
    final p = BazaarService.apply(fresh, product, receipt(product));
    expect(p.coins, 1500);
    expect(BazaarService.apply(p, product, receipt(product)), same(p));
    expect(p.receipts, isNot(contains('token')));
    for (final invalid in [
      receipt(Product.gold),
      receipt(product, state: PurchaseState.REFUNDED),
      receipt(product, token: ''),
      receipt(product, package: 'other')
    ]) {
      expect(
          () => BazaarService.apply(fresh, product, invalid), throwsStateError);
    }
    final club = BazaarService.apply(p, Product.club, receipt(Product.club));
    expect(club.club, true);
    expect(club.coins, p.coins);
  });
}
