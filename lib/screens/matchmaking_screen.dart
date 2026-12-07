import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../engine/bot_engine.dart';
import '../models/player_profile.dart';
import '../models/room_tier.dart';
import '../services/online_room_service.dart';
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
  final List<BotPlayer> _opponents = [];
  OnlineRoomService? _onlineService;
  StreamSubscription<List<BotPlayer>>? _peersSub;
  Timer? _backfillTimer;
  Timer? _botJoinTimer;
  bool _starting = false;
  bool _navigatedToGame = false;

  int get _neededOpponents => widget.room.maxPlayers - 1;

  @override
  void initState() {
    super.initState();
    _initMatchmaking();
  }

  Future<void> _initMatchmaking() async {
    if (OnlineRoomService.isOnlineEnabled) {
      final pid = 'p_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(9999)}';
      _onlineService = OnlineRoomService(playerId: pid);
      _peersSub = _onlineService!.peersStream.listen((peers) {
        if (!mounted || _starting) return;
        setState(() {
          _opponents
            ..removeWhere((p) => p.isRealPlayer)
            ..insertAll(0, peers.take(_neededOpponents));
        });
        if (_opponents.length >= _neededOpponents) {
          _launchGame();
        }
      });

      await _onlineService!.joinRoom(
        roomTierId: widget.room.id,
        profile: widget.profile,
      );

      // Wait up to 6 seconds for real players, then smart-backfill remaining slots
      _backfillTimer = Timer(const Duration(seconds: 6), _startSmartBackfill);
    } else {
      _startSmartBackfill();
    }
  }

  void _startSmartBackfill() {
    if (!mounted || _starting) return;
    final remaining = _neededOpponents - _opponents.length;
    if (remaining <= 0) {
      _launchGame();
      return;
    }

    final excludeNames = <String>{
      widget.profile.name,
      ..._opponents.map((e) => e.name),
    };
    final botsToAdd = BotEngine.generateRoomBots(
      count: remaining,
      maxCardsPerBot: 2,
      excludeNames: excludeNames,
    );

    int idx = 0;
    _botJoinTimer = Timer.periodic(const Duration(milliseconds: 520), (timer) {
      if (!mounted || _starting) {
        timer.cancel();
        return;
      }
      if (_opponents.length < _neededOpponents && idx < botsToAdd.length) {
        setState(() {
          _opponents.add(botsToAdd[idx]);
          idx++;
        });
      } else {
        timer.cancel();
        _launchGame();
      }
    });
  }

  void _launchGame() {
    if (_starting || !mounted) return;
    _backfillTimer?.cancel();
    _botJoinTimer?.cancel();
    setState(() => _starting = true);

    Future.delayed(const Duration(milliseconds: 700), () async {
      if (!mounted) return;
      _navigatedToGame = true;
      final updated =
          await Navigator.pushReplacement<PlayerProfile, PlayerProfile>(
        context,
        MaterialPageRoute(
          builder: (_) => GameScreen(
            room: widget.room,
            cardCount: widget.cardCount,
            profile: widget.profile,
            bots: List<BotPlayer>.from(_opponents),
            onlineService: _onlineService,
          ),
        ),
      );
      if (mounted && updated != null) {
        Navigator.pop(context, updated);
      }
    });
  }

  @override
  void dispose() {
    _backfillTimer?.cancel();
    _botJoinTimer?.cancel();
    _peersSub?.cancel();
    if (!_navigatedToGame) {
      _onlineService?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalJoined = _opponents.length + 1;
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
                  : 'در حال پیدا کردن هم‌بازی‌ها ($totalJoined / ${widget.room.maxPlayers})',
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
                  ...List.generate(_neededOpponents, (i) {
                    if (i < _opponents.length) {
                      final player = _opponents[i];
                      return _playerSlot(
                        name: player.name,
                        avatar: player.avatar,
                        subtitle: 'سطح ${player.level}',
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
