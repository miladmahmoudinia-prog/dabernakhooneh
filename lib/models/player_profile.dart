class PlayerProfile {
  final String name;
  final int coins;
  final int gems;
  final int xp;
  final int wins;
  final int gamesPlayed;
  final int weeklyScore;
  final String avatarEmoji;
  final String activeFrame;
  final List<String> unlockedFrames;
  final String lastDailyClaim;

  const PlayerProfile({
    required this.name,
    required this.coins,
    required this.gems,
    required this.xp,
    required this.wins,
    required this.gamesPlayed,
    required this.weeklyScore,
    required this.avatarEmoji,
    required this.activeFrame,
    required this.unlockedFrames,
    required this.lastDailyClaim,
  });

  int get level => (xp ~/ 150) + 1;
  double get levelProgress => (xp % 150) / 150.0;

  bool get canClaimDaily {
    final today = _todayKey();
    return lastDailyClaim != today;
  }

  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  factory PlayerProfile.initial() {
    return const PlayerProfile(
      name: 'مهمان دبرناخونه',
      coins: 500,
      gems: 15,
      xp: 0,
      wins: 0,
      gamesPlayed: 0,
      weeklyScore: 120,
      avatarEmoji: '😎',
      activeFrame: 'classic',
      unlockedFrames: ['classic'],
      lastDailyClaim: '',
    );
  }

  PlayerProfile copyWith({
    String? name,
    int? coins,
    int? gems,
    int? xp,
    int? wins,
    int? gamesPlayed,
    int? weeklyScore,
    String? avatarEmoji,
    String? activeFrame,
    List<String>? unlockedFrames,
    String? lastDailyClaim,
  }) {
    return PlayerProfile(
      name: name ?? this.name,
      coins: coins ?? this.coins,
      gems: gems ?? this.gems,
      xp: xp ?? this.xp,
      wins: wins ?? this.wins,
      gamesPlayed: gamesPlayed ?? this.gamesPlayed,
      weeklyScore: weeklyScore ?? this.weeklyScore,
      avatarEmoji: avatarEmoji ?? this.avatarEmoji,
      activeFrame: activeFrame ?? this.activeFrame,
      unlockedFrames: unlockedFrames ?? this.unlockedFrames,
      lastDailyClaim: lastDailyClaim ?? this.lastDailyClaim,
    );
  }
}
