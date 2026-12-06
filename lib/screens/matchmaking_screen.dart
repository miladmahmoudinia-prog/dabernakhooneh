import 'dart:async';
import 'package:flutter/material.dart';
import '../engine/bot_engine.dart';
import '../models/player_profile.dart';
import '../models/room_tier.dart';
import '../theme/app_theme.dart';
import 'game_screen.dart';

class MatchmakingScreen extends StatefulWidget {
  final RoomTier room;
  final int cardCount;
  final PlayerProfile profile;

  const MatchmakingScreen({
    super.key,
    required this.room,
    required this.cardCount,
    required this.profile,
  });

  @override
  State<MatchmakingScreen> createState() => _MatchmakingScreenState();
}

class _MatchmakingScreenState extends State<MatchmakingScreen> {
  late final List<BotPlayer> _allBots;
  final List<BotPlayer> _joinedBots = [];
  Timer? _timer;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    _allBots = BotEngine.generateRoomBots(count: 5, maxCardsPerBot: 2);
    _startJoining();
  }

  void _startJoining() {
    int idx = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 520), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (idx < _allBots.length) {
        setState(() {
          _joinedBots.add(_allBots[idx]);
          idx++;
        });
      } else {
        timer.cancel();
        setState(() => _starting = true);
        Future.delayed(const Duration(milliseconds: 700), () async {
          if (!mounted) return;
          final updated = await Navigator.pushReplacement<PlayerProfile, PlayerProfile>(
            context,
            MaterialPageRoute(
              builder: (_) => GameScreen(
                room: widget.room,
                cardCount: widget.cardCount,
                profile: widget.profile,
                bots: _allBots,
              ),
            ),
          );
          if (mounted && updated != null) {
            Navigator.pop(context, updated);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalJoined = _joinedBots.length + 1;
    return Scaffold(
      appBar: AppBar(title: Text(widget.room.title)),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Text(
              _starting
                  ? 'اتاق تکمیل شد! در حال شروع...'
                  : 'در حال پیدا کردن هم‌بازی‌ها ($totalJoined / 6)',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'کارت‌های انتخابی تو: ${widget.cardCount} عدد',
              style: const TextStyle(color: AppTheme.goldLight),
            ),
            const SizedBox(height: 28),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 1.5,
                children: [
                  _playerSlot(
                    name: '${widget.profile.name} (تو)',
                    avatar: widget.profile.avatarEmoji,
                    subtitle: 'سطح ${widget.profile.level}',
                    isMe: true,
                  ),
                  ...List.generate(5, (i) {
                    if (i < _joinedBots.length) {
                      final bot = _joinedBots[i];
                      return _playerSlot(
                        name: bot.name,
                        avatar: bot.avatar,
                        subtitle: 'سطح ${bot.level}',
                        isMe: false,
                      );
                    }
                    return _emptySlot();
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _playerSlot({
    required String name,
    required String avatar,
    required String subtitle,
    required bool isMe,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isMe ? AppTheme.gold : AppTheme.turquoise.withOpacity(0.5),
          width: isMe ? 2 : 1.2,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppTheme.bgDark,
            child: Text(avatar, style: const TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptySlot() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark.withOpacity(0.4),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white10),
      ),
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      ),
    );
  }
}
