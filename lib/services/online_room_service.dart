import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../engine/bot_engine.dart';
import '../models/player_profile.dart';

/// Optional Supabase configuration passed at build time via:
/// --dart-define=SUPABASE_URL=https://xxx.supabase.co
/// --dart-define=SUPABASE_ANON_KEY=eyJ...
class OnlineConfig {
  static const String supabaseUrl =
      String.fromEnvironment('SUPABASE_URL', defaultValue: '');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}

class OnlineRoomEvent {
  final String type; // 'number', 'claim_line', 'claim_daberna', 'chat', 'start'
  final Map<String, dynamic> payload;

  OnlineRoomEvent(this.type, this.payload);
}

class OnlineRoomService {
  static bool _initialized = false;
  static bool get isOnlineEnabled => _initialized && OnlineConfig.isConfigured;

  static Future<void> initIfConfigured() async {
    if (!OnlineConfig.isConfigured || _initialized) return;
    try {
      await Supabase.initialize(
        url: OnlineConfig.supabaseUrl,
        publishableKey: OnlineConfig.supabaseAnonKey,
      );
      _initialized = true;
    } catch (e) {
      debugPrint('Supabase init skipped: $e');
      _initialized = false;
    }
  }

  RealtimeChannel? _channel;
  final String playerId;
  final StreamController<List<BotPlayer>> _peersController =
      StreamController<List<BotPlayer>>.broadcast();
  final StreamController<OnlineRoomEvent> _eventsController =
      StreamController<OnlineRoomEvent>.broadcast();

  Stream<List<BotPlayer>> get peersStream => _peersController.stream;
  Stream<OnlineRoomEvent> get eventsStream => _eventsController.stream;

  final List<BotPlayer> _currentPeers = [];
  List<BotPlayer> get currentPeers => List.unmodifiable(_currentPeers);

  bool _isHost = true;
  bool get isHost => _isHost;

  OnlineRoomService({required this.playerId});

  Future<void> joinRoom({
    required String roomTierId,
    required PlayerProfile profile,
  }) async {
    if (!isOnlineEnabled) return;

    final client = Supabase.instance.client;
    final channelName = 'daberna_room_$roomTierId';
    _channel = client.channel(
      channelName,
      opts: const RealtimeChannelConfig(self: false),
    );

    _channel!
        .onPresenceSync((_) {
          _syncPeersFromPresence();
        })
        .onBroadcast(
          event: 'game_event',
          callback: (payload) {
            final type = payload['type'] as String? ?? '';
            final data = Map<String, dynamic>.from(
              (payload['data'] as Map?) ?? const {},
            );
            _eventsController.add(OnlineRoomEvent(type, data));
          },
        )
        .subscribe((status, [error]) async {
          if (status == RealtimeSubscribeStatus.subscribed) {
            await _channel?.track({
              'player_id': playerId,
              'name': profile.name,
              'avatar': profile.avatarEmoji,
              'level': profile.level,
              'joined_at': DateTime.now().millisecondsSinceEpoch,
            });
          }
        });
  }

  void _syncPeersFromPresence() {
    if (_channel == null) return;
    final states = _channel!.presenceState();
    final peers = <BotPlayer>[];
    String? earliestId;
    int earliestTime = 1 << 62;

    for (final state in states) {
      for (final p in state.presences) {
        final data = p.payload;
        final pid = data['player_id'] as String? ?? '';
        final joinedAt = (data['joined_at'] as num?)?.toInt() ?? 0;
        if (pid.isNotEmpty && joinedAt < earliestTime) {
          earliestTime = joinedAt;
          earliestId = pid;
        }
        if (pid.isEmpty || pid == playerId) continue;
        peers.add(
          BotPlayer(
            id: pid,
            name: data['name'] as String? ?? 'بازیکن',
            avatar: data['avatar'] as String? ?? '😎',
            level: (data['level'] as num?)?.toInt() ?? 1,
            cards: const [],
            focusSkill: 1.0,
            isRealPlayer: true,
          ),
        );
      }
    }

    _isHost = earliestId == null || earliestId == playerId;
    _currentPeers
      ..clear()
      ..addAll(peers);
    _peersController.add(currentPeers);
  }

  Future<void> broadcast(String type, Map<String, dynamic> data) async {
    if (!isOnlineEnabled || _channel == null) return;
    try {
      await _channel!.sendBroadcastMessage(
        event: 'game_event',
        payload: {'type': type, 'data': data},
      );
    } catch (_) {}
  }

  Future<void> dispose() async {
    try {
      if (_channel != null && isOnlineEnabled) {
        await Supabase.instance.client.removeChannel(_channel!);
      }
    } catch (_) {}
    await _peersController.close();
    await _eventsController.close();
  }
}
