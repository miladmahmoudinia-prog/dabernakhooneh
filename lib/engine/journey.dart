import '../models/player_profile.dart';
import '../models/room_tier.dart';

enum Goal { games, marks, rows, points, tenHits }

class Stage {
  final Goal goal;
  final int target, coins, gems;
  const Stage(this.goal, this.target, this.coins, [this.gems = 0]);

  String get description => switch (goal) {
        Goal.games =>
          target == 1 ? 'یک دست تا آخر بازی کن' : '$target دست تا آخر بازی کن',
        Goal.marks => '$target خانه را علامت بزن',
        Goal.rows =>
          target == 1 ? 'یک ردیف را کامل کن' : '$target ردیف را کامل کن',
        Goal.points => '$target امتیاز لیگ بگیر',
        Goal.tenHits =>
          'در $target دست، هر بار ۱۰ خانه از یک کارت را علامت بزن',
      };
}

class Journey {
  final RoomTier room;
  final int cleared, count;
  static const length = 6;
  Journey(PlayerProfile p, this.room)
      : cleared = (p.stages[room.id] ?? 0).clamp(0, length),
        count = p.stageCounts[room.id] ?? 0;

  List<Stage> get steps {
    final f = room.factor;
    return [
      Stage(Goal.games, f, 15 * f),
      Stage(Goal.marks, 10 + 10 * f, 20 * f),
      Stage(Goal.rows, f, 25 * f, 1),
      Stage(Goal.points, 80 * f * f, 30 * f),
      Stage(Goal.tenHits, 1 + f, 40 * f, 1),
      Stage(Goal.points, (120 + 40 * f) * f, 100 * f, 2 * f),
    ];
  }

  Stage? get active =>
      cleared == length || room.practice ? null : steps[cleared];

  // Finish at most one stage per completed hand. Award in the same profile
  // snapshot as the game, so reopening a dialog can never grant it again.
  PlayerProfile advance(PlayerProfile p,
      {required int points,
      required int marks,
      required int rows,
      required int bestCard}) {
    final step = active;
    if (step == null) return p;
    final value = count +
        switch (step.goal) {
          Goal.games => 1,
          Goal.marks => marks,
          Goal.rows => rows,
          Goal.points => points,
          Goal.tenHits => bestCard >= 10 ? 1 : 0,
        };
    final done = value >= step.target;
    return p.copyWith(
        stageCounts: {...p.stageCounts, room.id: done ? 0 : value},
        stages: {...p.stages, room.id: cleared + (done ? 1 : 0)},
        coins: p.coins + (done ? step.coins : 0),
        gems: p.gems + (done ? step.gems : 0));
  }
}
