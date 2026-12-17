import 'package:dabernakhooneh/engine/card_generator.dart';
import 'package:dabernakhooneh/engine/journey.dart';
import 'package:dabernakhooneh/engine/progression.dart';
import 'package:dabernakhooneh/models/player_profile.dart';
import 'package:dabernakhooneh/models/room_tier.dart';
import 'package:dabernakhooneh/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final date = DateTime(2026, 12, 17);
  const yard = RoomTier.gathering;
  const market = RoomTier.hangout;
  PlayerProfile play(PlayerProfile p, RoomTier room,
      {int marked = 0, bool win = false}) {
    final card = CardGenerator.generateMultiple(1).single;
    card.grid
        .expand((r) => r)
        .whereType<int>()
        .take(marked)
        .forEach(card.markNumber);
    return Progression.finish(p, room,
        line: false, won: win, now: date, cards: [card]);
  }

  test(
      '1.2 saved profile keeps wallet and progress persists separately across weeks',
      () async {
    SharedPreferences.setMockInitialValues(
        {'profile_v2': '{"coins":621,"xp":900,"gems":42,"club":true}'});
    final p = await StorageService.loadProfile();
    expect(p.stages, isEmpty);
    final a = play(p, yard, marked: 15);
    expect([a.coins, a.gems, a.club], [636, 42, true]);
    final b = play(play(a, yard, marked: 7), market);
    final c = play(b, RoomTier.training, marked: 15, win: true);
    await StorageService.saveProfile(c);
    final d = Progression.refresh(
        await StorageService.loadProfile(), date.add(const Duration(days: 12)));
    expect([
      Journey(d, yard).cleared,
      Journey(d, yard).count,
      Journey(d, market).cleared,
      Journey(d, market).count
    ], [
      1,
      7,
      0,
      1
    ]);
    expect(d.weeklyScore, 0);
    expect(d.stages.containsKey(RoomTier.training.id), false);
  });
  test(
      'actual marked cells, completed rows and ten hits count only on current stage',
      () {
    var p = play(PlayerProfile.initial(), yard, marked: 15);
    expect(Journey(p, yard).count, 0);
    p = play(p, yard, marked: 11);
    expect(Journey(p, yard).count, 11);
    p = play(p, yard, marked: 9);
    expect(Journey(p, yard).active!.goal, Goal.rows);
    p = play(p, yard, marked: 4);
    expect(Journey(p, yard).cleared, 2);
    p = play(p, yard, marked: 5);
    expect(Journey(p, yard).cleared, 3);
    p = play(p, yard, win: true, marked: 15);
    expect(Journey(p, yard).cleared, 4);
    p = play(p, yard, marked: 9);
    expect(Journey(p, yard).count, 0);
    p = play(p, yard, marked: 10);
    expect(Journey(p, yard).count, 1);
  });
  for (final room in RoomTier.allTiers) {
    test(
        'all six stages on ${room.name} possible without winning, rewards granted once',
        () {
      var p = const PlayerProfile(xp: 900);
      int hands = 0;
      while (Journey(p, room).active != null && hands++ < 100) {
        final path = Journey(p, room);
        final a = play(p, room, marked: 12);
        final complete = Journey(a, room).cleared > path.cleared;
        final level = a.level > p.level;
        expect(a.coins - p.coins,
            (level ? 35 : 0) + (complete ? path.active!.coins : 0));
        expect(a.gems - p.gems,
            (level ? 1 : 0) + (complete ? path.active!.gems : 0));
        p = a;
      }
      expect(Journey(p, room).cleared, 6);
      final again = play(p, room, marked: 15);
      expect(again.stages, p.stages);
      expect(again.coins - p.coins, again.level > p.level ? 35 : 0);
    });
  }
}
