import 'dart:math';
import '../models/daberna_card.dart';
import 'card_generator.dart';

class BotPlayer {
  final String id;
  final String name;
  final String avatar;
  final int level;
  final List<DabernaCard> cards;
  /// Slight chance a bot misses/delays a number so it feels genuinely human
  final double focusSkill;

  BotPlayer({
    required this.id,
    required this.name,
    required this.avatar,
    required this.level,
    required this.cards,
    required this.focusSkill,
  });

  int get bestRemaining => cards
      .map((c) => c.remainingCount)
      .reduce((a, b) => a < b ? a : b);

  bool get hasAnyLine => cards.any((c) => c.hasAnyLine);
  bool get hasFullHouse => cards.any((c) => c.isFullHouse);
}

class ChatMessage {
  final String senderName;
  final String senderAvatar;
  final String text;
  final bool isMe;
  final DateTime timestamp;

  ChatMessage({
    required this.senderName,
    required this.senderAvatar,
    required this.text,
    required this.isMe,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class BotEngine {
  static final Random _rng = Random();

  static const List<Map<String, String>> _persianProfiles = [
    {'name': 'سارا_تهران', 'avatar': '👩🏻'},
    {'name': 'امیرحسین', 'avatar': '🧔🏻'},
    {'name': 'مهسا_98', 'avatar': '🧕🏻'},
    {'name': 'رضایی_پرو', 'avatar': '🧑🏻‍💻'},
    {'name': 'نیما_شیراز', 'avatar': '😎'},
    {'name': 'پریناز', 'avatar': '🌸'},
    {'name': 'کاوه_اصفهان', 'avatar': '🦁'},
    {'name': 'نازنین_م', 'avatar': '✨'},
    {'name': 'پویا_گیمر', 'avatar': '🎮'},
    {'name': 'آیدا_77', 'avatar': '🦋'},
    {'name': 'سهیل_کینگ', 'avatar': '👑'},
    {'name': 'مریم_بانو', 'avatar': '🌷'},
    {'name': 'آرش_توربو', 'avatar': '⚡'},
    {'name': 'شبنم_تبریز', 'avatar': '🌙'},
    {'name': 'فرهاد_م', 'avatar': '🎩'},
    {'name': 'الناز_خ', 'avatar': '💫'},
  ];

  static const List<String> quickChatOptions = [
    'سلام بچه‌ها 👋',
    'ای بابا! 😅',
    'یه عدد مونده! 🔥',
    'شانس آوردی 👏',
    'دبرناااا! 🎉',
    'چه دست داغیه 🤩',
  ];

  static const List<String> _botGreetingPool = [
    'سلام به همه 👋',
    'بزن بریم! 🔥',
    'امشب دست منه 😎',
    'موفق باشید بچه‌ها ✨',
  ];

  static const List<String> _botReactionPool = [
    'ای بابا این عدد رو نداشتم 😅',
    'آخیش بالاخره اومد! 🙌',
    'چه نزدیکه! 🔥',
    'شانس آوردی 👏',
    'وای دو تا مونده 😱',
  ];

  static List<BotPlayer> generateRoomBots({
    required int count,
    int maxCardsPerBot = 2,
  }) {
    final shuffled = List<Map<String, String>>.from(_persianProfiles)
      ..shuffle(_rng);

    return List.generate(count, (i) {
      final profile = shuffled[i % shuffled.length];
      final cardCount = 1 + _rng.nextInt(maxCardsPerBot);
      return BotPlayer(
        id: 'bot_${i + 1}',
        name: profile['name']!,
        avatar: profile['avatar']!,
        level: 2 + _rng.nextInt(18),
        cards: CardGenerator.generateMultiple(cardCount),
        focusSkill: 0.82 + _rng.nextDouble() * 0.14,
      );
    });
  }

  static String randomGreeting() =>
      _botGreetingPool[_rng.nextInt(_botGreetingPool.length)];

  static String randomReaction() =>
      _botReactionPool[_rng.nextInt(_botReactionPool.length)];
}
