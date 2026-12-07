import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../engine/bot_engine.dart';
import '../engine/card_generator.dart';
import '../models/daberna_card.dart';
import '../models/player_profile.dart';
import '../models/room_tier.dart';
import '../services/online_room_service.dart';
import '../theme/app_theme.dart';

class GameScreen extends StatefulWidget {
  final RoomTier room;
  final int cardCount;
  final PlayerProfile profile;
  final List<BotPlayer> bots;
  final OnlineRoomService? onlineService;

  const GameScreen({
    super.key,
    required this.room,
    required this.cardCount,
    required this.profile,
    required this.bots,
    this.onlineService,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _EmotePopup {
  final int id;
  final String senderName;
  final String emoji;
  final bool isMe;

  const _EmotePopup({
    required this.id,
    required this.senderName,
    required this.emoji,
    required this.isMe,
  });
}

class _GameScreenState extends State<GameScreen> {
  final Random _rng = Random();
  late PlayerProfile _profile;
  late List<DabernaCard> _myCards;
  late List<int> _deck;
  final List<int> _calledNumbers = [];
  final List<_EmotePopup> _activeEmotes = [];

  Timer? _callTimer;
  StreamSubscription<OnlineRoomEvent>? _onlineSub;
  int _drawIndex = 0;
  int _selectedCardIndex = 0;
  int _emoteCounter = 0;
  bool _lineClaimed = false;
  String? _lineWinnerName;
  bool _gameOver = false;
  bool _autoDaub = false;
  int _coinsWonThisRound = 0;
  int _xpEarnedThisRound = 20;

  bool get _iHaveLineReady => !_lineClaimed && _myCards.any((c) => c.hasAnyLine);
  bool get _iHaveDabernaReady => !_gameOver && _myCards.any((c) => c.isFullHouse);

  bool get _isOnlineHost =>
      widget.onlineService == null || widget.onlineService!.isHost;

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
    _myCards = CardGenerator.generateMultiple(widget.cardCount);
    _deck = List<int>.generate(90, (i) => i + 1)..shuffle(_rng);

    _listenOnlineEvents();

    // Initial bot greeting emote
    final simulatedBots = widget.bots.where((b) => !b.isRealPlayer).toList();
    if (simulatedBots.isNotEmpty) {
      Future.delayed(const Duration(milliseconds: 900), () {
        if (!mounted || _gameOver) return;
        final bot = simulatedBots[_rng.nextInt(simulatedBots.length)];
        _pushEmote(
          senderName: bot.name,
          emoji: BotEngine.randomGreetingEmote(),
          isMe: false,
        );
      });
    }

    if (_isOnlineHost) {
      _startCaller();
    }
  }

  void _listenOnlineEvents() {
    final service = widget.onlineService;
    if (service == null) return;
    _onlineSub = service.eventsStream.listen((event) {
      if (!mounted || _gameOver) return;
      switch (event.type) {
        case 'number':
          final calledValue = (event.payload['value'] as num?)?.toInt();
          if (calledValue != null && !_calledNumbers.contains(calledValue)) {
            _handleIncomingNumber(calledValue);
          }
          break;
        case 'claim_line':
          if (!_lineClaimed) {
            final name = event.payload['name'] as String? ?? 'بازیکن';
            setState(() {
              _lineClaimed = true;
              _lineWinnerName = name;
            });
            _pushEmote(
              senderName: name,
              emoji: '🔥',
              isMe: false,
            );
          }
          break;
        case 'claim_daberna':
          if (!_gameOver) {
            final name = event.payload['name'] as String? ?? 'بازیکن';
            _finishGame(winnerName: name, iWonFullHouse: false);
          }
          break;
        case 'emote':
          final name = event.payload['name'] as String? ?? 'بازیکن';
          final emoji = event.payload['emoji'] as String? ?? '';
          if (emoji.isNotEmpty) {
            _pushEmote(
              senderName: name,
              emoji: emoji,
              isMe: false,
            );
          }
          break;
      }
    });
  }

  void _startCaller() {
    _callNextNumber();
    _callTimer = Timer.periodic(const Duration(milliseconds: 2800), (_) {
      if (_gameOver || _drawIndex >= _deck.length) {
        _callTimer?.cancel();
        return;
      }
      _callNextNumber();
    });
  }

  void _callNextNumber() {
    final num = _deck[_drawIndex++];
    widget.onlineService?.broadcast('number', {'value': num});
    _handleIncomingNumber(num);
  }

  void _handleIncomingNumber(int num) {
    setState(() {
      _calledNumbers.insert(0, num);
    });

    if (_autoDaub) {
      for (final card in _myCards) {
        if (card.containsNumber(num)) {
          card.markNumber(num);
        }
      }
      setState(() {});
    }

    _processBotsForNumber(num);
  }

  void _processBotsForNumber(int num) {
    for (final bot in widget.bots) {
      if (bot.isRealPlayer) continue;
      final hasNum = bot.cards.any((c) => c.containsNumber(num));
      if (!hasNum) continue;

      // Human-like reaction delay between 700ms and 2200ms
      final delayMs = 700 + _rng.nextInt(1500);
      Future.delayed(Duration(milliseconds: delayMs), () {
        if (!mounted || _gameOver) return;
        if (_rng.nextDouble() > bot.focusSkill) return; // occasional human miss

        setState(() {
          for (final card in bot.cards) {
            card.markNumber(num);
          }
        });

        // Bot must also "press" Line / Daberna with human reaction delay
        if (!_lineClaimed && bot.hasAnyLine) {
          Future.delayed(Duration(milliseconds: bot.claimDelayMs), () {
            if (!mounted || _gameOver || _lineClaimed) return;
            _lineClaimed = true;
            _lineWinnerName = bot.name;
            _pushEmote(
              senderName: bot.name,
              emoji: '🔥',
              isMe: false,
            );
            setState(() {});
          });
        }

        if (bot.hasFullHouse && !_gameOver) {
          Future.delayed(Duration(milliseconds: bot.claimDelayMs), () {
            if (!mounted || _gameOver) return;
            _finishGame(winnerName: bot.name, iWonFullHouse: false);
          });
        } else if (_rng.nextDouble() < 0.09) {
          _pushEmote(
            senderName: bot.name,
            emoji: BotEngine.randomReactionEmote(),
            isMe: false,
          );
        }
      });
    }
  }

  void _onCellTap(DabernaCard card, int number) {
    if (_gameOver) return;
    if (!_calledNumbers.contains(number)) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('عدد $number هنوز خونده نشده!'),
          duration: const Duration(milliseconds: 900),
        ),
      );
      return;
    }

    if (card.markedNumbers.contains(number)) return;

    HapticFeedback.mediumImpact();
    setState(() {
      card.markNumber(number);
    });
  }

  void _onClaimLinePressed() {
    if (_gameOver) return;
    if (_lineClaimed) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خط اول رو $_lineWinnerName زودتر زد!')),
      );
      return;
    }
    if (!_myCards.any((c) => c.hasAnyLine)) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('هنوز هیچ خطت کامل نشده! اول همه ۵ عدد یک ردیف رو پر کن.'),
          duration: Duration(milliseconds: 1200),
        ),
      );
      return;
    }

    HapticFeedback.heavyImpact();
    setState(() {
      _lineClaimed = true;
      _lineWinnerName = _profile.name;
      _coinsWonThisRound += widget.room.linePrize;
      _xpEarnedThisRound += 40;
    });
    widget.onlineService?.broadcast('claim_line', {
      'name': _profile.name,
      'avatar': _profile.avatarEmoji,
    });
    _pushEmote(
      senderName: _profile.name,
      emoji: '🎉',
      isMe: true,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.emerald,
        content: Text(
          'آفرین! جایزه خط اول (+${widget.room.linePrize} سکه) مال تو شد! 🎉',
        ),
      ),
    );
  }

  void _onClaimDabernaPressed() {
    if (_gameOver) return;
    if (!_myCards.any((c) => c.isFullHouse)) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('هنوز دبرنا نشدی! باید هر ۱۵ عدد یک کارتت کامل پر بشه.'),
          duration: Duration(milliseconds: 1300),
        ),
      );
      return;
    }

    HapticFeedback.heavyImpact();
    widget.onlineService?.broadcast('claim_daberna', {
      'name': _profile.name,
      'avatar': _profile.avatarEmoji,
    });
    _coinsWonThisRound += widget.room.fullHousePrize;
    _xpEarnedThisRound += 100;
    _finishGame(winnerName: _profile.name, iWonFullHouse: true);
  }

  void _useLuckyDaub() {
    if (_gameOver) return;
    if (_profile.gems < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('برای مهره شانسی ۲ الماس لازمه 💎')),
      );
      return;
    }

    // Pick card closest to winning
    final bestCard = List<DabernaCard>.from(_myCards)
      ..sort((a, b) => a.remainingCount.compareTo(b.remainingCount));
    final target = bestCard.first.firstUnmarkedNumber;
    if (target == null) return;

    setState(() {
      _profile = _profile.copyWith(gems: _profile.gems - 2);
      bestCard.first.markNumber(target);
    });
    HapticFeedback.heavyImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.gold,
        content: Text(
          '✨ مهره شانسی عدد $target رو برات پر کرد!',
          style: const TextStyle(color: AppTheme.bgDark, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  void _toggleAutoDaub() {
    if (_autoDaub) return;
    if (_profile.gems < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('برای خط‌زن خودکار ۱ الماس لازمه 💎')),
      );
      return;
    }
    setState(() {
      _profile = _profile.copyWith(gems: _profile.gems - 1);
      _autoDaub = true;
      for (final card in _myCards) {
        for (final num in _calledNumbers) {
          if (card.containsNumber(num)) card.markNumber(num);
        }
      }
    });
  }

  void _pushEmote({
    required String senderName,
    required String emoji,
    required bool isMe,
  }) {
    if (!mounted) return;
    final id = ++_emoteCounter;
    final popup = _EmotePopup(
      id: id,
      senderName: senderName,
      emoji: emoji,
      isMe: isMe,
    );
    setState(() {
      _activeEmotes.insert(0, popup);
      if (_activeEmotes.length > 3) _activeEmotes.removeLast();
    });
    Future.delayed(const Duration(milliseconds: 3500), () {
      if (!mounted) return;
      setState(() {
        _activeEmotes.removeWhere((e) => e.id == id);
      });
    });
  }

  void _sendEmote(String emoji) {
    HapticFeedback.selectionClick();
    widget.onlineService?.broadcast('emote', {
      'name': _profile.name,
      'emoji': emoji,
    });
    _pushEmote(
      senderName: _profile.name,
      emoji: emoji,
      isMe: true,
    );
  }

  void _showEmotePicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'ارسال شکلک',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: AppTheme.goldLight,
                  ),
                ),
                const SizedBox(height: 14),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.2,
                  ),
                  itemCount: BotEngine.emoteOptions.length,
                  itemBuilder: (_, i) {
                    final emoji = BotEngine.emoteOptions[i];
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        Navigator.pop(ctx);
                        _sendEmote(emoji);
                      },
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppTheme.bgDark,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Text(
                          emoji,
                          style: const TextStyle(fontSize: 30),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  int _unmarkedCalledCount(DabernaCard card) {
    int count = 0;
    for (final row in card.grid) {
      for (final val in row) {
        if (val != null &&
            _calledNumbers.contains(val) &&
            !card.markedNumbers.contains(val)) {
          count++;
        }
      }
    }
    return count;
  }

  void _finishGame({required String winnerName, required bool iWonFullHouse}) {
    _gameOver = true;
    _callTimer?.cancel();

    final updatedProfile = _profile.copyWith(
      coins: _profile.coins + _coinsWonThisRound,
      xp: _profile.xp + _xpEarnedThisRound,
      wins: _profile.wins + (iWonFullHouse ? 1 : 0),
      gamesPlayed: _profile.gamesPlayed + 1,
      weeklyScore: _profile.weeklyScore + (iWonFullHouse ? 150 : 30),
    );
    _profile = updatedProfile;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          iWonFullHouse ? '🏆 دبرناااا! برنده شدی!' : 'پایان بازی',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: iWonFullHouse ? AppTheme.gold : AppTheme.textPrimary,
            fontWeight: FontWeight.w900,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              iWonFullHouse
                  ? 'کارتت کامل شد و کل جایزه اتاق رو بردی!'
                  : '$winnerName زودتر دبرنا شد! دست بعدی مال توئه 💪',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.bgDark,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Text('سکه برنده شده: +$_coinsWonThisRound 🪙',
                      style: const TextStyle(
                          color: AppTheme.gold, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('تجربه (XP): +$_xpEarnedThisRound ⭐',
                      style: const TextStyle(fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Center(
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context, updatedProfile);
              },
              child: const Text('بازگشت به لابی'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _callTimer?.cancel();
    _onlineSub?.cancel();
    widget.onlineService?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentNum = _calledNumbers.isNotEmpty ? _calledNumbers.first : null;
    final history = _calledNumbers.skip(1).take(5).toList();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.pop(context, _profile);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.room.title),
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.pop(context, _profile),
          ),
          actions: [
            IconButton(
              tooltip: 'ارسال شکلک',
              onPressed: _showEmotePicker,
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.gold.withOpacity(0.18),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.gold.withOpacity(0.6)),
                ),
                child: const Icon(
                  Icons.emoji_emotions_rounded,
                  color: AppTheme.goldLight,
                  size: 20,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Center(
                child: Text(
                  '💎 ${_profile.gems}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            _buildCallerHeader(currentNum, history),
            _buildOpponentsStrip(),
            if (_activeEmotes.isNotEmpty) _buildEmotePopupStrip(),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: _buildDabernaCardWidget(
                      _myCards[_selectedCardIndex],
                      key: ValueKey(_myCards[_selectedCardIndex].id),
                    ),
                  ),
                ),
              ),
            ),
            _buildBottomActionPanel(),
          ],
        ),
      ),
    );
  }

  Widget _buildCallerHeader(int? currentNum, List<int> history) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.gold.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            child: Container(
              key: ValueKey(currentNum),
              width: 58,
              height: 58,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AppTheme.goldLight, AppTheme.gold],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Text(
                currentNum != null ? '$currentNum' : '--',
                style: const TextStyle(
                  color: AppTheme.bgDark,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _lineClaimed
                      ? 'خط اول: $_lineWinnerName ✓'
                      : 'جایزه خط اول: ${widget.room.linePrize} 🪙',
                  style: TextStyle(
                    fontSize: 12,
                    color: _lineClaimed ? AppTheme.turquoise : AppTheme.goldLight,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: history.map((n) {
                    return Container(
                      margin: const EdgeInsets.only(left: 6),
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppTheme.bgDark,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Text(
                        '$n',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          Text(
            '${_calledNumbers.length}/90',
            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildOpponentsStrip() {
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: widget.bots.length,
        itemBuilder: (_, i) {
          final bot = widget.bots[i];
          return Container(
            margin: const EdgeInsets.only(left: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(
              children: [
                Text(bot.avatar, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Text(bot.name, style: const TextStyle(fontSize: 11)),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: bot.bestRemaining <= 3
                        ? AppTheme.coral.withOpacity(0.3)
                        : AppTheme.bgDark,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${bot.bestRemaining} مونده',
                    style: TextStyle(
                      fontSize: 10,
                      color: bot.bestRemaining <= 3
                          ? AppTheme.coral
                          : AppTheme.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmotePopupStrip() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      height: 76,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: _activeEmotes.map((emote) {
          return Container(
            width: 96,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: emote.isMe
                  ? AppTheme.gold.withOpacity(0.18)
                  : AppTheme.surfaceDark,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: emote.isMe ? AppTheme.gold : AppTheme.turquoise.withOpacity(0.6),
                width: 1.5,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  emote.emoji,
                  style: const TextStyle(fontSize: 30),
                ),
                const SizedBox(height: 2),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: const BoxDecoration(
                    color: AppTheme.bgDark,
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
                  ),
                  child: Text(
                    emote.senderName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDabernaCardWidget(DabernaCard card, {Key? key}) {
    return Container(
      key: key,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.turquoise.withOpacity(0.55), width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'کارت شماره ${card.id}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: AppTheme.goldLight,
                ),
              ),
              Text(
                '${card.remainingCount} عدد تا دبرنا',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: List.generate(3, (row) {
                return Row(
                  children: List.generate(9, (col) {
                    final val = card.grid[row][col];
                    final isMarked =
                        val != null && card.markedNumbers.contains(val);
                    final isCalled =
                        val != null && _calledNumbers.contains(val);

                    return Expanded(
                      child: GestureDetector(
                        onTap: val != null ? () => _onCellTap(card, val) : null,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          height: 50,
                          margin: const EdgeInsets.all(2.5),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: val == null
                                ? AppTheme.bgDark.withOpacity(0.45)
                                : isMarked
                                    ? AppTheme.turquoise
                                    : isCalled
                                        ? AppTheme.gold.withOpacity(0.28)
                                        : AppTheme.bgDark,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: isMarked
                                  ? AppTheme.goldLight
                                  : isCalled
                                      ? AppTheme.gold
                                      : Colors.white12,
                              width: isCalled && !isMarked ? 1.8 : 1,
                            ),
                          ),
                          child: val == null
                              ? null
                              : Text(
                                  '$val',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                    color: isMarked
                                        ? AppTheme.bgDark
                                        : AppTheme.textPrimary,
                                  ),
                                ),
                        ),
                      ),
                    );
                  }),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActionPanel() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Manual Claim Buttons: Line & Daberna (fastest tap wins!)
          Row(
            children: [
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: _lineClaimed ? null : _onClaimLinePressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _iHaveLineReady
                        ? AppTheme.gold
                        : AppTheme.bgDark,
                    foregroundColor: _iHaveLineReady
                        ? AppTheme.bgDark
                        : AppTheme.textSecondary,
                    side: BorderSide(
                      color: _iHaveLineReady ? AppTheme.goldLight : Colors.white24,
                      width: _iHaveLineReady ? 2 : 1,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                  icon: const Icon(Icons.linear_scale_rounded, size: 18),
                  label: Text(
                    _lineClaimed
                        ? 'خط اول گرفته شد'
                        : _iHaveLineReady
                            ? 'بزن یک خط! 🔥'
                            : 'یک خط!',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: ElevatedButton.icon(
                  onPressed: _onClaimDabernaPressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _iHaveDabernaReady
                        ? AppTheme.emerald
                        : AppTheme.coral.withOpacity(0.85),
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: _iHaveDabernaReady ? AppTheme.goldLight : Colors.white24,
                      width: _iHaveDabernaReady ? 2.5 : 1,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                  icon: const Icon(Icons.emoji_events_rounded, size: 20),
                  label: Text(
                    _iHaveDabernaReady ? 'بزن دبرناااا! 🎉' : 'دبرنا! 🏆',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _autoDaub ? null : _toggleAutoDaub,
                  icon: const Icon(Icons.bolt_rounded, size: 18),
                  label: Text(
                    _autoDaub ? 'خط‌زن خودکار فعاله ✓' : 'خط‌زن خودکار (۱ 💎)',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _useLuckyDaub,
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: const Text(
                    'مهره شانسی (۲ 💎)',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
          if (_myCards.length > 1) ...[
            const SizedBox(height: 10),
            _buildCardSwitcherBar(),
          ],
        ],
      ),
    );
  }

  Widget _buildCardSwitcherBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_myCards.length, (i) {
        final card = _myCards[i];
        final isSelected = i == _selectedCardIndex;
        final pendingHits = _unmarkedCalledCount(card);

        return Expanded(
          child: GestureDetector(
            onTap: () {
              if (_selectedCardIndex != i) {
                HapticFeedback.selectionClick();
                setState(() => _selectedCardIndex = i);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: EdgeInsets.symmetric(
                vertical: isSelected ? 10 : 8,
                horizontal: 8,
              ),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.gold.withOpacity(0.22)
                    : AppTheme.bgDark,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected
                      ? AppTheme.goldLight
                      : pendingHits > 0
                          ? AppTheme.coral
                          : Colors.white12,
                  width: isSelected ? 2 : 1.2,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'کارت ${i + 1}',
                    style: TextStyle(
                      fontSize: isSelected ? 13 : 12,
                      fontWeight: FontWeight.w800,
                      color: isSelected
                          ? AppTheme.goldLight
                          : AppTheme.textSecondary,
                    ),
                  ),
                  if (pendingHits > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.coral,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$pendingHits',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}
