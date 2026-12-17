import 'journey.dart';
import '../models/daberna_card.dart';
import 'dart:math';
import '../models/player_profile.dart';
import '../models/room_tier.dart';

typedef Prize = ({int coins, int gems});
typedef Standing = ({String name, int score, bool me});
typedef Quest = ({String title, int count, int goal, int coins, int gems});

enum League {
  bronze('برنزی', 0, 0, 0),
  silver('نقره‌ای', 120, 60, 1),
  gold('طلایی', 360, 120, 2),
  ruby('یاقوت', 800, 200, 3),
  diamond('الماس', 1500, 350, 5);

  const League(this.title, this.threshold, this.coins, this.gems);
  final String title;
  final int threshold, coins, gems;
  League? get next => this == diamond ? null : values[index + 1];

  static League at(int score) => values.lastWhere((l) => score >= l.threshold);
}

class Progression {
  // Civil days avoid DST rounding. Weeks begin on Saturday, local time.
  static int dayOf(DateTime at) => DateTime.utc(at.year, at.month, at.day)
      .difference(DateTime.utc(1970))
      .inDays;
  static String key(DateTime at) => '${at.year}-${at.month}-${at.day}';
  static int weekOf(DateTime at) =>
      dayOf(at) - (at.weekday - DateTime.saturday) % 7;
  static const _rivals = [
    'آهو',
    'نیما',
    'ساحل',
    'آرمان',
    'بهار',
    'مانی',
    'دریا',
    'شهرام',
    'شادی'
  ];
  static List<Standing> board(PlayerProfile p, {bool finalDay = false}) {
    final elapsed = finalDay ? 7 : (p.day - p.week + 1).clamp(1, 7);
    final entries = <Standing>[(name: p.name, score: p.weeklyScore, me: true)];
    // Stable opponents for the whole week, independent of spending and results.
    for (var i = 0; i < _rivals.length; i++) {
      final target = 100 + i * i * 22 + (p.week * 31 + i * 83) % 95;
      entries.add((
        name: _rivals[(i + p.week) % _rivals.length],
        score: target * elapsed ~/ 7,
        me: false
      ));
    }
    return entries
      ..sort((a, b) {
        final diff = b.score.compareTo(a.score);
        return diff != 0
            ? diff
            : a.me
                ? -1
                : b.me
                    ? 1
                    : a.name.compareTo(b.name);
      });
  }

  static Prize podium(int rank) => switch (rank) {
        1 => (coins: 500, gems: 6),
        2 => (coins: 300, gems: 4),
        3 => (coins: 150, gems: 2),
        _ => (coins: 0, gems: 0)
      };

  static PlayerProfile refresh(PlayerProfile p, DateTime now) {
    final day = dayOf(now), week = weekOf(now);
    if (day <= p.day) return p;
    if (p.week != 0 && week > p.week) {
      final rank = board(p, finalDay: true).indexWhere((e) => e.me) + 1;
      final prize = podium(rank);
      final tier = League.at(p.weeklyScore);
      // Bank unclaimed milestone prizes too, even after several weeks away.
      final pending = League.values.skip(1).where((l) => canTakeTier(p, l));
      final coins = pending.fold(prize.coins, (sum, l) => sum + l.coins);
      final gems = pending.fold(prize.gems, (sum, l) => sum + l.gems);
      p = p.copyWith(
          weeklyScore: 0,
          tierMask: 0,
          lastSeason:
              p.weeklyScore > 0 ? '${tier.title} • رتبه $rank' : p.lastSeason,
          seasonCoins: p.seasonCoins + coins,
          seasonGems: p.seasonGems + gems);
    }
    return p.copyWith(
        day: day,
        week: week,
        dailyGames: 0,
        dailyLines: 0,
        dailyWins: 0,
        missionMask: 0);
  }

  static PlayerProfile takeSeason(PlayerProfile p) => p.copyWith(
      coins: p.coins + p.seasonCoins,
      gems: p.gems + p.seasonGems,
      seasonCoins: 0,
      seasonGems: 0);

  static bool canTakeTier(PlayerProfile p, League l) =>
      l.index > 0 &&
      p.weeklyScore >= l.threshold &&
      (p.tierMask & (1 << l.index)) == 0;
  static PlayerProfile takeTier(PlayerProfile p, League l) => !canTakeTier(p, l)
      ? p
      : p.copyWith(
          coins: p.coins + l.coins,
          gems: p.gems + l.gems,
          tierMask: p.tierMask | (1 << l.index));

  static int streakFor(PlayerProfile p, DateTime now) {
    if (p.lastDailyClaim == key(now)) return max(1, p.streak);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    return p.lastDailyClaim == key(yesterday) ? max(1, p.streak) % 7 + 1 : 1;
  }

  static Prize daily(int streak, bool club) => (
        coins: [70, 80, 90, 100, 120, 150, 230][streak - 1] * (club ? 2 : 1),
        gems: streak == 7
            ? 4
            : streak % 3 == 0
                ? 2
                : 1
      );
  static bool canTakeDaily(PlayerProfile p, DateTime now) =>
      p.day <= dayOf(now) && p.lastDailyClaim != key(now);
  static PlayerProfile takeDaily(PlayerProfile p, DateTime now) {
    if (!canTakeDaily(p, now)) return p;
    p = refresh(p, now);
    final n = streakFor(p, now);
    final prize = daily(n, p.club);
    return p.copyWith(
        coins: p.coins + prize.coins,
        gems: p.gems + prize.gems,
        lastDailyClaim: key(now),
        streak: n);
  }

  static List<Quest> quests(PlayerProfile p) => [
        (
          title: 'یک دست تا آخر بازی کن',
          count: p.dailyGames,
          goal: 1,
          coins: p.club ? 60 : 30,
          gems: 0
        ),
        (
          title: 'سه دست بازی کن',
          count: p.dailyGames,
          goal: 3,
          coins: p.club ? 120 : 60,
          gems: 1
        ),
        (
          title: 'خط اول را بگیر',
          count: p.dailyLines,
          goal: 1,
          coins: p.club ? 80 : 40,
          gems: 1
        ),
        (
          title: 'یک بار دبرنا شو',
          count: p.dailyWins,
          goal: 1,
          coins: p.club ? 160 : 80,
          gems: 2
        ),
      ];
  static bool canTakeQuest(PlayerProfile p, int i) {
    final q = quests(p)[i];
    return (p.missionMask & (1 << i)) == 0 && q.count >= q.goal;
  }

  static PlayerProfile takeQuest(PlayerProfile p, int i) {
    if (!canTakeQuest(p, i)) return p;
    final q = quests(p)[i];
    return p.copyWith(
        coins: p.coins + q.coins,
        gems: p.gems + q.gems,
        missionMask: p.missionMask | (1 << i));
  }

  static PlayerProfile enter(PlayerProfile p, RoomTier room, int cards) {
    final fee = room.cardPrice * cards;
    if (cards < 1 ||
        cards > 4 ||
        p.coins < fee ||
        p.level < room.minLevel ||
        (room.practice && cards != 1)) {
      throw StateError('Invalid entry');
    }
    return p.copyWith(coins: p.coins - fee);
  }

  static PlayerProfile finish(PlayerProfile p, RoomTier room,
      {required bool line,
      required bool won,
      required DateTime now,
      List<DabernaCard> cards = const []}) {
    p = refresh(p, now);
    if (room.practice) {
      return p.copyWith(coins: p.coins + min(25, max(0, 50 - p.coins)));
    }
    final score = (20 + (line ? 30 : 0) + (won ? 80 : 0)) * room.factor;
    final xp = 20 + (line ? 30 : 0) + (won ? 70 : 0);
    final levelUp = (p.xp + xp) ~/ 150 > p.xp ~/ 150;
    final updated = p.copyWith(
        coins: p.coins +
            (line ? room.linePrize : 0) +
            (won ? room.fullHousePrize : 0) +
            (levelUp ? 35 : 0),
        gems: p.gems + (levelUp ? 1 : 0),
        xp: p.xp + xp,
        gamesPlayed: p.gamesPlayed + 1,
        wins: p.wins + (won ? 1 : 0),
        weeklyScore: p.weeklyScore + score,
        dailyGames: p.dailyGames + 1,
        dailyLines: p.dailyLines + (line ? 1 : 0),
        dailyWins: p.dailyWins + (won ? 1 : 0));
    return Journey(p, room).advance(updated,
        points: score,
        marks: cards.fold<int>(0, (n, c) => n + c.markedNumbers.length),
        rows: cards.fold<int>(
            0, (n, c) => n + [0, 1, 2].where(c.isRowComplete).length),
        bestCard: cards.fold<int>(0, (n, c) => max(n, c.markedNumbers.length)));
  }
}
