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

  /// Human-like reaction time (ms) before pressing Line / Daberna button
  final int claimDelayMs;
  final bool isRealPlayer;

  BotPlayer({
    required this.id,
    required this.name,
    required this.avatar,
    required this.level,
    required this.cards,
    required this.focusSkill,
    this.claimDelayMs = 1300,
    this.isRealPlayer = false,
  });

  int get bestRemaining => cards.isEmpty
      ? 15
      : cards.map((c) => c.remainingCount).reduce((a, b) => a < b ? a : b);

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
  static final List<String> _recentNames = [];

  static const List<String> _firstNames = [
    'سارا',
    'امیر',
    'مهسا',
    'رضا',
    'نیما',
    'پریناز',
    'کاوه',
    'نازنین',
    'پویا',
    'آیدا',
    'سهیل',
    'مریم',
    'آرش',
    'شبنم',
    'فرهاد',
    'الناز',
    'علی',
    'زهرا',
    'حسین',
    'فاطمه',
    'مهدی',
    'نگار',
    'سینا',
    'هستی',
    'پدرام',
    'شقایق',
    'امیرحسین',
    'یاسمن',
    'بهنام',
    'ملیکا',
    'سعید',
    'دنیا',
    'حمید',
    'ستاره',
    'احسان',
    'آرزو',
    'رامین',
    'غزل',
    'میلاد',
    'تارا',
    'کیان',
    'رها',
    'سامان',
    'باران',
    'ماهان',
    'سوگند',
    'شایان',
    'پریسا',
    'عرفان',
    'نرگس',
    'پارسا',
    'سحر',
    'مرتضی',
    'لیلا',
    'یاسر',
    'مینا',
  ];

  static const List<String> _suffixes = [
    '', '', '', // natural plain names
    '_تهران', '_شیراز', '_اصفهان', '_تبریز', '_مشهد', '_رشت', '_کرج',
    '_77', '_78', '_79', '_80', '_81', '_82', '_98', '_99', '_01',
    '_م', '_خ', '_ن', '_س', '_پرو', '_گیمر', '_کینگ', '_توربو', '_استار',
    '1375', '1378', '1380', '2024', '_جونیور', '_پلاس',
  ];

  static const List<String> _avatars = [
    '👩🏻',
    '🧔🏻',
    '🧕🏻',
    '🧑🏻‍💻',
    '😎',
    '🌸',
    '🦁',
    '✨',
    '🎮',
    '🦋',
    '👑',
    '🌷',
    '⚡',
    '🌙',
    '🎩',
    '💫',
    '🦊',
    '🐼',
    '🔥',
    '🎯',
    '🍀',
    '🌟',
    '🎵',
    '💎',
  ];

  static const List<String> emoteOptions = [
    '😎',
    '❤️',
    '😂',
    '🔥',
    '😱',
    '👏',
    '🤩',
    '😤',
  ];

  static const List<String> _botGreetingEmotes = [
    '👋',
    '😎',
    '🔥',
    '🤩',
    '❤️',
  ];

  static const List<String> _botReactionEmotes = [
    '🔥',
    '😱',
    '😂',
    '👏',
    '😤',
    '🤩',
    '😎',
    '❤️',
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
    'سلام بچه‌ها، بزنیم! 🎯',
    'یه دست مشتی بریم 🙌',
  ];

  static const List<String> _botReactionPool = [
    'ای بابا این عدد رو نداشتم 😅',
    'آخیش بالاخره اومد! 🙌',
    'چه نزدیکه! 🔥',
    'شانس آوردی 👏',
    'وای دو تا مونده 😱',
    'عجب دستی شده! 🤩',
    'یه دونه دیگه بیاد حله 🤞',
  ];

  static String _generateUniqueName(Set<String> usedInRoom) {
    for (int attempt = 0; attempt < 40; attempt++) {
      final first = _firstNames[_rng.nextInt(_firstNames.length)];
      final suffix = _suffixes[_rng.nextInt(_suffixes.length)];
      final candidate = '$first$suffix';
      if (!usedInRoom.contains(candidate) &&
          !_recentNames.contains(candidate)) {
        _recentNames.add(candidate);
        if (_recentNames.length > 45) {
          _recentNames.removeAt(0);
        }
        usedInRoom.add(candidate);
        return candidate;
      }
    }
    final fallback =
        '${_firstNames[_rng.nextInt(_firstNames.length)]}_${10 + _rng.nextInt(89)}';
    usedInRoom.add(fallback);
    return fallback;
  }

  static List<BotPlayer> generateRoomBots({
    required int count,
    int maxCardsPerBot = 2,
    int difficulty = 1,
    Set<String>? excludeNames,
  }) {
    final used = <String>{...?excludeNames};
    return List.generate(count, (i) {
      final name = _generateUniqueName(used);
      final avatar = _avatars[_rng.nextInt(_avatars.length)];
      final cardCount = 1 + _rng.nextInt(maxCardsPerBot);
      return BotPlayer(
        id: 'bot_${DateTime.now().microsecondsSinceEpoch}_$i',
        name: name,
        avatar: avatar,
        level: 1 + difficulty * 3 + _rng.nextInt(6),
        cards: CardGenerator.generateMultiple(cardCount),
        focusSkill: 0.78 + difficulty * 0.05 + _rng.nextDouble() * 0.06,
        claimDelayMs: 1750 - difficulty * 350 + _rng.nextInt(850),
      );
    });
  }

  static String randomGreeting() =>
      _botGreetingPool[_rng.nextInt(_botGreetingPool.length)];

  static String randomReaction() =>
      _botReactionPool[_rng.nextInt(_botReactionPool.length)];

  static String randomGreetingEmote() =>
      _botGreetingEmotes[_rng.nextInt(_botGreetingEmotes.length)];

  static String randomReactionEmote() =>
      _botReactionEmotes[_rng.nextInt(_botReactionEmotes.length)];
}
