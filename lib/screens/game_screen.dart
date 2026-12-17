import '../engine/journey.dart';
import '../theme/scenery.dart';
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../engine/bot_engine.dart';
import '../engine/card_generator.dart';
import '../engine/progression.dart';
import '../theme/widgets.dart';
import '../models/daberna_card.dart';
import '../models/player_profile.dart';
import '../models/room_tier.dart';
import '../services/online_room_service.dart';
import '../theme/app_theme.dart';

class GameScreen extends StatefulWidget {
  final Future<void> Function(PlayerProfile) onSave;
  final RoomTier room;
  final int cardCount;
  final PlayerProfile profile;
  final List<BotPlayer> bots;
  final OnlineRoomService? onlineService;

  const GameScreen({
    super.key,
    required this.onSave,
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
  bool _wonLine = false, _usedLucky = false, _leaving = false;
  Timer? _endTimer;
  Timer? _hostWatch;
  bool _localFallback = false;
  bool _showNumbers = false;
  Future<void> _writes = Future.value();
  Future<void> _store(PlayerProfile p) {
    final saved = _writes.then((_) => widget.onSave(p));
    _writes = saved.catchError((Object error) {
      if (mounted) notice(context, 'ذخیره انجام نشد. دوباره تلاش کن.');
    });
    return saved;
  }

  bool get _iHaveLineReady =>
      !_lineClaimed && _myCards.any((c) => c.hasAnyLine);
  bool get _iHaveDabernaReady =>
      !_gameOver && _myCards.any((c) => c.isFullHouse);

  bool get _isOnlineHost =>
      _localFallback ||
      widget.onlineService == null ||
      widget.onlineService!.isHost;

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
    } else {
      _watchHost();
    }
  }

  void _watchHost() {
    _hostWatch?.cancel();
    _hostWatch = Timer(const Duration(seconds: 9), () {
      if (!mounted || _gameOver || _calledNumbers.length == 90) return;
      _localFallback = true;
      _onlineSub?.cancel();
      _deck.removeWhere(_calledNumbers.contains);
      _drawIndex = 0;
      notice(context, 'ارتباط با میز قطع شد. دست را روی گوشی ادامه بده.');
      _startCaller();
    });
  }

  void _listenOnlineEvents() {
    final service = widget.onlineService;
    if (service == null) return;
    _onlineSub = service.eventsStream.listen((event) {
      if (!mounted || _gameOver) return;
      switch (event.type) {
        case 'number':
          final calledValue = (event.payload['value'] as num?)?.toInt();
          if (_callTimer == null &&
              calledValue != null &&
              calledValue >= 1 &&
              calledValue <= 90 &&
              !_calledNumbers.contains(calledValue)) {
            _watchHost();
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
    _callTimer =
        Timer.periodic(Duration(milliseconds: widget.room.callMs), (_) {
      if (_gameOver || _drawIndex >= _deck.length) {
        _callTimer?.cancel();
        return;
      }
      _callNextNumber();
    });
  }

  void _broadcast(String type, Map<String, dynamic> data) {
    if (!_localFallback) widget.onlineService?.broadcast(type, data);
  }

  void _callNextNumber() {
    final num = _deck[_drawIndex++];
    _broadcast('number', {'value': num});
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

    if (_isOnlineHost) _processBotsForNumber(num);
    if (_calledNumbers.length == 90) {
      _endTimer = Timer(const Duration(seconds: 7), () {
        if (mounted && !_gameOver) {
          _finishGame(winnerName: '', iWonFullHouse: false);
        }
      });
    }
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
        if (_calledNumbers.length < 90 && _rng.nextDouble() > bot.focusSkill) {
          return;
        }

        setState(() {
          for (final card in bot.cards) {
            card.markNumber(num);
            // Recover a missed call occasionally, never an uncalled number.
            if (_rng.nextDouble() < .35) {
              for (final past in _calledNumbers.reversed) {
                if (!card.markedNumbers.contains(past) &&
                    card.markNumber(past)) {
                  break;
                }
              }
            }
          }
        });

        // Bot must also "press" Line / Daberna with human reaction delay
        if (!_lineClaimed && bot.hasAnyLine) {
          Future.delayed(Duration(milliseconds: bot.claimDelayMs), () {
            if (!mounted || _gameOver || _lineClaimed) return;
            _lineClaimed = true;
            _lineWinnerName = bot.name;
            _broadcast('claim_line', {'name': bot.name});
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
            _broadcast('claim_daberna', {'name': bot.name});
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
          content:
              Text('هنوز هیچ خطت کامل نشده! اول همه ۵ عدد یک ردیف رو پر کن.'),
          duration: Duration(milliseconds: 1200),
        ),
      );
      return;
    }

    HapticFeedback.heavyImpact();
    setState(() {
      _lineClaimed = true;
      _lineWinnerName = _profile.name;
      _wonLine = true;
    });
    _broadcast('claim_line', {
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
          widget.room.practice
              ? 'خط اول رو گرفتی!'
              : fa(
                  'خط اول مال تو شد! ${widget.room.linePrize} سکه در پایان دست'),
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
          content:
              Text('هنوز دبرنا نشدی! باید هر ۱۵ عدد یک کارتت کامل پر بشه.'),
          duration: Duration(milliseconds: 1300),
        ),
      );
      return;
    }

    HapticFeedback.heavyImpact();
    _broadcast('claim_daberna', {
      'name': _profile.name,
      'avatar': _profile.avatarEmoji,
    });

    _finishGame(winnerName: _profile.name, iWonFullHouse: true);
  }

  void _useLuckyDaub() {
    if (_usedLucky || _gameOver) return;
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
      _usedLucky = true;
      _selectedCardIndex = _myCards.indexOf(bestCard.first);
      bestCard.first.markNumber(target);
    });
    _store(_profile);
    HapticFeedback.heavyImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.gold,
        content: Text(
          '✨ مهره شانسی عدد $target رو برات پر کرد!',
          style: const TextStyle(
              color: AppTheme.bgDark, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  void _toggleAutoDaub() {
    if (_autoDaub || _gameOver) return;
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
    _store(_profile);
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
    _broadcast('emote', {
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

  Future<void> _leave() async {
    if (_gameOver || _leaving) return;
    _leaving = true;
    final quit = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: const Text('از میز خارج می‌شی؟'),
                content: Text(widget.room.practice
                    ? 'با خروج، پاداش تمرین نمی‌گیری.'
                    : 'هزینه کارت برنمی‌گردد و جایزه و امتیاز این دست ثبت نمی‌شود.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('خروج')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('ادامه بازی'))
                ]));
    _leaving = false;
    if (!mounted || _gameOver || quit != true) return;
    _gameOver = true;
    _callTimer?.cancel();
    await _saveBeforeExit();
    if (mounted) Navigator.pop(context, _profile);
  }

  Future<void> _saveBeforeExit() async {
    while (mounted) {
      try {
        await _store(_profile);
        return;
      } catch (_) {
        if (!mounted) return;
        final retry = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (ctx) =>
                AlertDialog(title: const Text('نتیجه ذخیره نشد'), actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('ادامه بدون ذخیره')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('تلاش دوباره'))
                ]));
        if (retry != true) return;
      }
    }
  }

  Future<void> _finishGame(
      {required String winnerName, required bool iWonFullHouse}) async {
    if (_gameOver) return;
    _gameOver = true;
    _callTimer?.cancel();
    _endTimer?.cancel();
    _hostWatch?.cancel();
    final route = ModalRoute.of(context);
    if (route != null) Navigator.popUntil(context, (r) => r == route);
    ScaffoldMessenger.of(context).clearSnackBars();
    final now = DateTime.now();
    final before = Progression.refresh(_profile, now);
    final after = Progression.finish(before, widget.room,
        line: _wonLine, won: iWonFullHouse, now: now, cards: _myCards);
    final oldPath = Journey(before, widget.room),
        path = Journey(after, widget.room);
    final completed = oldPath.cleared < path.cleared;
    final league = League.at(after.weeklyScore);
    setState(() => _profile = after);
    await _saveBeforeExit();
    if (!mounted) return;
    await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => PopScope(
            canPop: false,
            child: AlertDialog(
                scrollable: true,
                title: Text(iWonFullHouse ? 'دبرنا! بردی' : 'پایان دست',
                    textAlign: TextAlign.center, style: heading),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  TweenAnimationBuilder<double>(
                      tween: Tween(begin: .35, end: 1),
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOutBack,
                      builder: (_, v, child) =>
                          Transform.scale(scale: v, child: child),
                      child: completed
                          ? const Treasure('chest', 88)
                          : iWonFullHouse
                              ? const Treasure('cup', 88)
                              : Medallion(
                                  Icons.flag_rounded, widget.room.accentColor,
                                  size: 64)),
                  const SizedBox(height: 12),
                  Text(
                      winnerName.isEmpty
                          ? 'هر ۹۰ مهره خوانده شد. کسی دبرنا نزد.'
                          : 'برنده دبرنا • $winnerName',
                      textAlign: TextAlign.center),
                  if (_lineClaimed)
                    Text('خط اول • $_lineWinnerName', style: muted),
                  const Divider(height: 24),
                  if (after.coins > before.coins || after.gems > before.gems)
                    Text(
                        'مجموع جایزه • ${loot(after.coins - before.coins, after.gems - before.gems)}',
                        style: gold,
                        textAlign: TextAlign.center),
                  if (!widget.room.practice) ...[
                    Text(fa(
                        '${after.xp - before.xp} تجربه • ${after.weeklyScore - before.weeklyScore} امتیاز لیگ')),
                    if (after.level > before.level)
                      Text(fa('سطح ${after.level} • ۳۵ سکه و ۱ الماس در جایزه'),
                          style: gold),
                    if (league != League.at(before.weeklyScore))
                      Text('صعود به لیگ ${league.title}!', style: gold),
                    Meter(after.levelProgress),
                    if (completed)
                      Text(
                          path.active == null
                              ? 'صندوق ${widget.room.location} باز شد!'
                              : fa('مرحله ${path.cleared} تمام شد!'),
                          style: gold),
                    if (path.active case final step?) ...[
                      Text(
                          fa('مرحله ${path.cleared + 1} • ${step.description}'),
                          textAlign: TextAlign.center),
                      Text(fa('${path.count} از ${step.target}'), style: muted),
                      Meter(path.count / step.target,
                          color: AppTheme.goldLight),
                    ],
                    if (Progression.quests(after)
                        .asMap()
                        .keys
                        .any((i) => Progression.canTakeQuest(after, i)))
                      const Text('جایزه مأموریت در بخش جایزه‌ها آماده است.',
                          style: muted)
                  ],
                  Text(fa('موجودی ${after.coins} سکه'), style: muted),
                ]),
                actions: [
                  Center(
                      child: ElevatedButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('بازگشت به لابی')))
                ])));
    if (mounted) Navigator.pop(context, after);
  }

  @override
  void dispose() {
    _callTimer?.cancel();
    _endTimer?.cancel();
    _hostWatch?.cancel();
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
        _leave();
      },
      child: Backdrop(widget.room,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: Text(widget.room.title),
              leading: IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: _leave,
              ),
              actions: [
                IconButton(
                  tooltip: 'ارسال شکلک',
                  onPressed: _showEmotePicker,
                  icon: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: AppTheme.gold.withValues(alpha: 0.6)),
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
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Treasure('gem', 23),
                      Text(fa(_profile.gems),
                          style: const TextStyle(fontWeight: FontWeight.w800))
                    ]),
                  ),
                ),
              ],
            ),
            body: SafeArea(child: LayoutBuilder(builder: (_, constraints) {
              final compact = constraints.maxHeight < 640;
              final roomForBoard = constraints.maxHeight >= 735 &&
                  MediaQuery.textScalerOf(context).scale(14) <= 16;
              return Column(children: [
                InkWell(
                    onTap: roomForBoard
                        ? null
                        : () => setState(() => _showNumbers = !_showNumbers),
                    child:
                        _buildCallerHeader(currentNum, history, roomForBoard)),
                if (currentNum != null && _calledNumbers.length < 90)
                  Padding(
                      padding: const EdgeInsets.fromLTRB(22, 0, 22, 6),
                      child: TweenAnimationBuilder<double>(
                          key: ValueKey('timer$currentNum'),
                          duration: Duration(milliseconds: widget.room.callMs),
                          tween: Tween(begin: 1, end: 0),
                          builder: (_, v, __) => LinearProgressIndicator(
                              value: v,
                              backgroundColor: AppTheme.surfaceDark,
                              color: AppTheme.goldLight,
                              minHeight: 3,
                              borderRadius: BorderRadius.circular(4)))),
                AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: _activeEmotes.isNotEmpty
                        ? _buildEmotePopupStrip()
                        : _buildOpponentsStrip()),
                if (roomForBoard) _numberBoard(),
                Expanded(
                    child: Center(
                        child: SingleChildScrollView(
                            child: !roomForBoard && _showNumbers
                                ? InkWell(
                                    onTap: () =>
                                        setState(() => _showNumbers = false),
                                    child: Column(children: [
                                      _numberBoard(),
                                      const Text('بازگشت به کارت', style: gold)
                                    ]))
                                : GestureDetector(
                                    onHorizontalDragEnd: (details) {
                                      final speed =
                                          details.primaryVelocity ?? 0;
                                      if (speed.abs() < 120 ||
                                          _myCards.length == 1) {
                                        return;
                                      }
                                      setState(() => _selectedCardIndex =
                                          (_selectedCardIndex +
                                                  (speed > 0 ? 1 : -1)) %
                                              _myCards.length);
                                    },
                                    child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 3),
                                        child: AnimatedSwitcher(
                                            duration: const Duration(
                                                milliseconds: 180),
                                            child: _buildDabernaCardWidget(
                                                _myCards[_selectedCardIndex],
                                                key: ValueKey(
                                                    _myCards[_selectedCardIndex]
                                                        .id),
                                                compact: compact))))))),
                _buildBottomActionPanel(),
              ]);
            })),
          )),
    );
  }

  Widget _numberBoard() {
    final called = _calledNumbers.toSet();
    return Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 2),
        child: Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                    6,
                    (r) => Row(
                            children: List.generate(15, (c) {
                          final n = r * 15 + c + 1;
                          final hit = called.contains(n);
                          final latest = hit && _calledNumbers.first == n;
                          return Expanded(
                              child: Container(
                                  height: 22,
                                  margin: const EdgeInsets.all(1),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(5),
                                      color: latest
                                          ? AppTheme.goldLight
                                          : hit
                                              ? const Color(0xFF174E57)
                                              : AppTheme.surfaceDark),
                                  child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(fa(n),
                                          style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 12,
                                              color: latest
                                                  ? AppTheme.bgDark
                                                  : hit
                                                      ? const Color(0xFF93FFEB)
                                                      : AppTheme
                                                          .textSecondary)))));
                        }))))));
  }

  Widget _buildCallerHeader(
      int? currentNum, List<int> history, bool roomForBoard) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.gold.withValues(alpha: 0.4)),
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
                gradient: RadialGradient(
                    center: Alignment(-.28, -.38),
                    radius: .79,
                    colors: [
                      Color(0xFFFFFDEA),
                      AppTheme.goldLight,
                      AppTheme.gold,
                      Color(0xFFB36B25)
                    ],
                    stops: [
                      0,
                      .48,
                      .8,
                      1
                    ]),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black45,
                      blurRadius: 5,
                      offset: Offset(0, 3))
                ],
              ),
              child: Text(
                currentNum != null ? fa(currentNum) : '--',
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
                      : widget.room.practice
                          ? 'تمرین خط اول'
                          : fa('خط اول • ${widget.room.linePrize} سکه'),
                  style: TextStyle(
                    fontSize: 12,
                    color:
                        _lineClaimed ? AppTheme.turquoise : AppTheme.goldLight,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      children: history.map((n) {
                        return Container(
                          margin: const EdgeInsets.only(left: 6),
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: const RadialGradient(
                                center: Alignment(-.3, -.4),
                                radius: .76,
                                colors: [
                                  Color(0xFF63879A),
                                  Color(0xFF203746),
                                  Color(0xFF041521)
                                ]),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white38),
                          ),
                          child: Text(
                            fa(n),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        );
                      }).toList(),
                    )),
              ],
            ),
          ),
          Column(children: [
            if (!roomForBoard)
              Icon(_showNumbers ? Icons.style_rounded : Icons.grid_view_rounded,
                  size: 18,
                  color: AppTheme.turquoise,
                  semanticLabel: 'جدول اعداد'),
            Text(fa('${_calledNumbers.length}/90'),
                style: muted, textDirection: TextDirection.ltr)
          ]),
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: bot.bestRemaining <= 3
                        ? AppTheme.coral.withValues(alpha: 0.3)
                        : AppTheme.bgDark,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    bot.isRealPlayer
                        ? 'آنلاین'
                        : fa('ربات • ${bot.bestRemaining} مونده'),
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

  Widget _buildEmotePopupStrip() => SizedBox(
      height: 44,
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (final e in _activeEmotes)
          Flexible(
              child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text('${e.emoji}  ${e.senderName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color:
                              e.isMe ? AppTheme.goldLight : AppTheme.turquoise,
                          fontWeight: FontWeight.w700))))
      ]));

  Widget _buildDabernaCardWidget(DabernaCard card,
      {Key? key, required bool compact}) {
    return Container(
      key: key,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: AppTheme.turquoise.withValues(alpha: 0.55), width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                fa('کارت شماره ${card.id}'),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: AppTheme.goldLight,
                ),
              ),
              Text(
                fa('${card.remainingCount} عدد تا دبرنا'),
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
                          height: compact ? 34 : 50,
                          margin: const EdgeInsets.all(1.5),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: val == null
                                ? AppTheme.bgDark.withValues(alpha: 0.45)
                                : isMarked
                                    ? AppTheme.turquoise
                                    : isCalled
                                        ? AppTheme.gold.withValues(alpha: 0.28)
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
                                  fa(val),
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
                    backgroundColor:
                        _iHaveLineReady ? AppTheme.gold : AppTheme.bgDark,
                    foregroundColor: _iHaveLineReady
                        ? AppTheme.bgDark
                        : AppTheme.textSecondary,
                    side: BorderSide(
                      color:
                          _iHaveLineReady ? AppTheme.goldLight : Colors.white24,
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
                        : AppTheme.coral.withValues(alpha: 0.85),
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: _iHaveDabernaReady
                          ? AppTheme.goldLight
                          : Colors.white24,
                      width: _iHaveDabernaReady ? 2.5 : 1,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                  icon: const Icon(Icons.emoji_events_rounded, size: 20),
                  label: Text(
                    _iHaveDabernaReady ? 'بزن دبرنا!' : 'دبرنا!',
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
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: _autoDaub ? null : _toggleAutoDaub,
                  icon: const Icon(Icons.bolt_rounded, size: 18),
                  label: Text(
                    _autoDaub ? 'خودکار فعال' : 'خودکار • ۱ الماس',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: _usedLucky ? null : _useLuckyDaub,
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: Text(
                    _usedLucky ? 'استفاده شد' : 'شانسی • ۲ الماس',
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
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: EdgeInsets.symmetric(
                vertical: 8,
                horizontal: 2,
              ),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.gold.withValues(alpha: 0.22)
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
                  Flexible(
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            fa('کارت ${i + 1}'),
                            style: TextStyle(
                              fontSize: isSelected ? 13 : 12,
                              fontWeight: FontWeight.w800,
                              color: isSelected
                                  ? AppTheme.goldLight
                                  : AppTheme.textSecondary,
                            ),
                          ))),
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
