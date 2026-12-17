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
  final int streak;
  final int day;
  final int week;
  final int dailyGames;
  final int dailyLines;
  final int dailyWins;
  final int missionMask;
  final int tierMask;
  final bool club;
  final List<String> receipts;
  final String lastSeason;
  final int seasonCoins;
  final int seasonGems;
  // Per-room progress is permanent and independent of weekly league resets.
  final Map<String, int> stages;
  final Map<String, int> stageCounts;
  const PlayerProfile({
    this.name = 'مهمان دبرناخونه',
    this.coins = 500,
    this.gems = 15,
    this.xp = 0,
    this.wins = 0,
    this.gamesPlayed = 0,
    this.weeklyScore = 0,
    this.avatarEmoji = '😎',
    this.activeFrame = 'classic',
    this.unlockedFrames = const ['classic'],
    this.lastDailyClaim = '',
    this.streak = 0,
    this.day = 0,
    this.week = 0,
    this.dailyGames = 0,
    this.dailyLines = 0,
    this.dailyWins = 0,
    this.missionMask = 0,
    this.tierMask = 0,
    this.club = false,
    this.receipts = const <String>[],
    this.lastSeason = '',
    this.seasonCoins = 0,
    this.seasonGems = 0,
    this.stageCounts = const {},
    this.stages = const {},
  });
  factory PlayerProfile.initial() => const PlayerProfile();
  int get level => xp ~/ 150 + 1;
  double get levelProgress => (xp % 150) / 150;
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
    int? streak,
    int? day,
    int? week,
    int? dailyGames,
    int? dailyLines,
    int? dailyWins,
    int? missionMask,
    int? tierMask,
    bool? club,
    List<String>? receipts,
    String? lastSeason,
    int? seasonCoins,
    int? seasonGems,
    Map<String, int>? stageCounts,
    Map<String, int>? stages,
  }) =>
      PlayerProfile(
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
        streak: streak ?? this.streak,
        day: day ?? this.day,
        week: week ?? this.week,
        dailyGames: dailyGames ?? this.dailyGames,
        dailyLines: dailyLines ?? this.dailyLines,
        dailyWins: dailyWins ?? this.dailyWins,
        missionMask: missionMask ?? this.missionMask,
        tierMask: tierMask ?? this.tierMask,
        club: club ?? this.club,
        receipts: receipts ?? this.receipts,
        lastSeason: lastSeason ?? this.lastSeason,
        seasonCoins: seasonCoins ?? this.seasonCoins,
        seasonGems: seasonGems ?? this.seasonGems,
        stageCounts: stageCounts ?? this.stageCounts,
        stages: stages ?? this.stages,
      );
  Map<String, dynamic> toJson() => {
        'name': name,
        'coins': coins,
        'gems': gems,
        'xp': xp,
        'wins': wins,
        'gamesPlayed': gamesPlayed,
        'weeklyScore': weeklyScore,
        'avatarEmoji': avatarEmoji,
        'activeFrame': activeFrame,
        'unlockedFrames': unlockedFrames,
        'lastDailyClaim': lastDailyClaim,
        'streak': streak,
        'day': day,
        'week': week,
        'dailyGames': dailyGames,
        'dailyLines': dailyLines,
        'dailyWins': dailyWins,
        'missionMask': missionMask,
        'tierMask': tierMask,
        'club': club,
        'receipts': receipts,
        'lastSeason': lastSeason,
        'seasonCoins': seasonCoins,
        'seasonGems': seasonGems,
        'stageCounts': stageCounts,
        'stages': stages,
      };
  factory PlayerProfile.fromJson(Map<String, dynamic> json) => PlayerProfile(
        name: json['name'] as String? ?? 'مهمان دبرناخونه',
        coins: json['coins'] as int? ?? 500,
        gems: json['gems'] as int? ?? 15,
        xp: json['xp'] as int? ?? 0,
        wins: json['wins'] as int? ?? 0,
        gamesPlayed: json['gamesPlayed'] as int? ?? 0,
        weeklyScore: json['weeklyScore'] as int? ?? 0,
        avatarEmoji: json['avatarEmoji'] as String? ?? '😎',
        activeFrame: json['activeFrame'] as String? ?? 'classic',
        unlockedFrames: (json['unlockedFrames'] as List?)?.cast<String>() ??
            const ['classic'],
        lastDailyClaim: json['lastDailyClaim'] as String? ?? '',
        streak: json['streak'] as int? ?? 0,
        day: json['day'] as int? ?? 0,
        week: json['week'] as int? ?? 0,
        dailyGames: json['dailyGames'] as int? ?? 0,
        dailyLines: json['dailyLines'] as int? ?? 0,
        dailyWins: json['dailyWins'] as int? ?? 0,
        missionMask: json['missionMask'] as int? ?? 0,
        tierMask: json['tierMask'] as int? ?? 0,
        club: json['club'] as bool? ?? false,
        receipts:
            (json['receipts'] as List?)?.cast<String>() ?? const <String>[],
        lastSeason: json['lastSeason'] as String? ?? '',
        seasonCoins: json['seasonCoins'] as int? ?? 0,
        seasonGems: json['seasonGems'] as int? ?? 0,
        stageCounts:
            (json['stageCounts'] as Map?)?.cast<String, int>() ?? const {},
        stages: (json['stages'] as Map?)?.cast<String, int>() ?? const {},
      );
}
