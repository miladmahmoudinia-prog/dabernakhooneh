import 'package:shared_preferences/shared_preferences.dart';
import '../models/player_profile.dart';

class StorageService {
  static const _kName = 'player_name';
  static const _kCoins = 'player_coins';
  static const _kGems = 'player_gems';
  static const _kXp = 'player_xp';
  static const _kWins = 'player_wins';
  static const _kGames = 'player_games';
  static const _kWeekly = 'player_weekly_score';
  static const _kAvatar = 'player_avatar';
  static const _kActiveFrame = 'player_active_frame';
  static const _kUnlockedFrames = 'player_unlocked_frames';
  static const _kLastDaily = 'player_last_daily';

  static Future<PlayerProfile> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final initial = PlayerProfile.initial();
    return PlayerProfile(
      name: prefs.getString(_kName) ?? initial.name,
      coins: prefs.getInt(_kCoins) ?? initial.coins,
      gems: prefs.getInt(_kGems) ?? initial.gems,
      xp: prefs.getInt(_kXp) ?? initial.xp,
      wins: prefs.getInt(_kWins) ?? initial.wins,
      gamesPlayed: prefs.getInt(_kGames) ?? initial.gamesPlayed,
      weeklyScore: prefs.getInt(_kWeekly) ?? initial.weeklyScore,
      avatarEmoji: prefs.getString(_kAvatar) ?? initial.avatarEmoji,
      activeFrame: prefs.getString(_kActiveFrame) ?? initial.activeFrame,
      unlockedFrames:
          prefs.getStringList(_kUnlockedFrames) ?? initial.unlockedFrames,
      lastDailyClaim: prefs.getString(_kLastDaily) ?? initial.lastDailyClaim,
    );
  }

  static Future<void> saveProfile(PlayerProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kName, profile.name);
    await prefs.setInt(_kCoins, profile.coins);
    await prefs.setInt(_kGems, profile.gems);
    await prefs.setInt(_kXp, profile.xp);
    await prefs.setInt(_kWins, profile.wins);
    await prefs.setInt(_kGames, profile.gamesPlayed);
    await prefs.setInt(_kWeekly, profile.weeklyScore);
    await prefs.setString(_kAvatar, profile.avatarEmoji);
    await prefs.setString(_kActiveFrame, profile.activeFrame);
    await prefs.setStringList(_kUnlockedFrames, profile.unlockedFrames);
    await prefs.setString(_kLastDaily, profile.lastDailyClaim);
  }
}
