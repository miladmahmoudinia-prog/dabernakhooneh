import 'dart:async';
import 'package:flutter/material.dart';
import '../engine/progression.dart';
import '../models/player_profile.dart';
import '../models/room_tier.dart';
import '../services/online_room_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';
import 'leaderboard_screen.dart';
import 'matchmaking_screen.dart';
import 'rewards_screen.dart';
import 'shop_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  PlayerProfile _profile = PlayerProfile.initial();
  int _navIndex = 0;
  bool _loaded = false, _busy = false, _inRoom = false, _failed = false;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _load() async {
    try {
      final p = Progression.refresh(
          await StorageService.loadProfile(), DateTime.now());
      await StorageService.saveProfile(p);
      if (mounted) {
        setState(() {
          _profile = p;
          _loaded = true;
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _refresh() {
    if (!_loaded || _busy || _inRoom) return;
    final p = Progression.refresh(_profile, DateTime.now());
    if (p != _profile) _updateProfile(p);
  }

  Future<void> _persist(PlayerProfile p) async {
    await StorageService.saveProfile(p);
    if (mounted) setState(() => _profile = p);
  }

  Future<bool> _updateProfile(PlayerProfile p) async {
    if (_busy || _inRoom) return false;
    setState(() => _busy = true);
    try {
      await _persist(p);
      return true;
    } catch (_) {
      if (mounted) notice(context, 'ذخیره انجام نشد. دوباره تلاش کن.');
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _redeem(PlayerProfile Function(PlayerProfile) transform) async {
    final before = Progression.refresh(_profile, DateTime.now());
    final after = transform(before);
    if (await _updateProfile(after) && mounted) {
      if (before == after) {
        notice(context, 'فهرست جایزه‌ها تازه شد.');
        return;
      }
      final prize = loot(after.coins - before.coins, after.gems - before.gems);
      showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
                  title: const Center(
                      child: Medallion(Icons.redeem, AppTheme.goldLight,
                          size: 80)),
                  content: Text('$prize\nبه حسابت اضافه شد',
                      style: heading, textAlign: TextAlign.center),
                  actions: [
                    Center(
                        child: FilledButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('باشه')))
                  ]));
    }
  }

  void _editProfileDialog() {
    final controller = TextEditingController(text: _profile.name);
    final avatars = ['😎', '🦁', '👑', '👩🏻', '🧔🏻', '🎮', '🌸', '⚡'];
    String selectedAvatar = _profile.avatarEmoji;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: AppTheme.surfaceDark,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('ویرایش پروفایل'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                maxLength: 16,
                decoration: InputDecoration(
                  labelText: 'نام نمایشی در اتاق‌ها',
                  filled: true,
                  fillColor: AppTheme.bgDark,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: avatars.map((emoji) {
                  final active = emoji == selectedAvatar;
                  return GestureDetector(
                    onTap: () => setModalState(() => selectedAvatar = emoji),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: active
                            ? AppTheme.turquoise.withValues(alpha: 0.25)
                            : AppTheme.bgDark,
                        border: Border.all(
                          color:
                              active ? AppTheme.turquoise : Colors.transparent,
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(emoji, style: const TextStyle(fontSize: 22)),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('انصراف'),
            ),
            ElevatedButton(
              onPressed: () {
                final newName = controller.text.trim();
                if (newName.isNotEmpty) {
                  _updateProfile(
                    _profile.copyWith(
                        name: newName, avatarEmoji: selectedAvatar),
                  );
                }
                Navigator.pop(ctx);
              },
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
  }

  void _tab(int i) {
    if (_busy || _inRoom) return;
    _refresh();
    setState(() => _navIndex = i);
  }

  Future<void> _select(RoomTier room) async {
    if (_inRoom || _busy) return;
    if (_profile.level < room.minLevel) {
      notice(
          context, 'با بازی در میزهای قبلی به سطح ${fa(room.minLevel)} برس.');
      return;
    }
    var count = 1;
    final cards = await showModalBottomSheet<int>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (ctx) => StatefulBuilder(builder: (ctx, update) {
              final cost = count * room.cardPrice;
              final afford = _profile.coins >= cost;
              return SafeArea(
                  child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(room.title, style: heading),
                        const SizedBox(height: 8),
                        if (room.practice)
                          const Text(
                              'یک کارت رایگان • بدون امتیاز لیگ و مأموریت. با تمام کردن هر دست تا ۲۵ سکه می‌گیری تا موجودی‌ات به ۵۰ برسد.',
                              textAlign: TextAlign.center)
                        else ...[
                          Text(
                              'خط اول ${fa(room.linePrize)}  •  دبرنا ${fa(room.fullHousePrize)} سکه',
                              style: gold),
                          const SizedBox(height: 16),
                          Row(children: [
                            for (var n = 1; n <= 4; n++)
                              Expanded(
                                  child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 2),
                                      child: Panel(
                                          inset: 6,
                                          feature: n == count,
                                          accent: n == count
                                              ? room.accentColor
                                              : Colors.white24,
                                          onTap: () => update(() => count = n),
                                          child: Column(children: [
                                            Icon(Icons.style_rounded,
                                                color: n == count
                                                    ? room.accentColor
                                                    : Colors.white60),
                                            Text('${fa(n)} کارت', style: muted),
                                            Text(fa(n * room.cardPrice),
                                                style: gold)
                                          ]))))
                          ]),
                          Text(
                              'موجودی ${fa(_profile.coins)} سکه • هزینه موقع شروع دست کم می‌شود.',
                              style: muted,
                              textAlign: TextAlign.center),
                        ],
                        const SizedBox(height: 14),
                        SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                                onPressed: () =>
                                    Navigator.pop(ctx, afford ? count : 0),
                                child: Text(afford
                                    ? room.practice
                                        ? 'شروع تمرین'
                                        : 'شروع با ${fa(cost)} سکه'
                                    : '${fa(cost - _profile.coins)} سکه کم داری • فروشگاه'))),
                        if (!afford)
                          TextButton(
                              onPressed: () => Navigator.pop(ctx, -1),
                              child: const Text('تمرین رایگان'))
                      ])));
            }));
    if (!mounted || cards == null || _inRoom) return;
    if (cards == 0) {
      _tab(3);
      return;
    }
    if (cards == -1) {
      _select(RoomTier.training);
      return;
    }
    _inRoom = true;
    try {
      await Navigator.push<PlayerProfile>(
          context,
          MaterialPageRoute(
              builder: (_) => MatchmakingScreen(
                    room: room,
                    cardCount: cards,
                    profile: _profile,
                    onSave: _persist,
                  )));
    } finally {
      _inRoom = false;
      if (mounted) _refresh();
    }
  }

  void _help() {
    showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
                scrollable: true,
                title: const Text('چطور بازی کنم؟'),
                content: const Text(
                    'از بین ۹۰ مهره، هر بار یک عدد خوانده می‌شود. عددهای خوانده‌شده روی کارت طلایی می‌شوند. لمسشان کن تا علامت بخورند.\n\nبا کامل کردن ۵ عدد یک ردیف، «یک خط» را بزن. برای بردن دست هر ۱۵ عدد یک کارت را پر کن و زودتر از بقیه «دبرنا» را بزن.\n\nنقطه روی کارت‌های دیگر تعداد عددهای جاافتاده را نشان می‌دهد. خط‌زن خودکار فقط علامت می‌زند. دکمه برد را خودت بزن. مهره شانسی در هر دست فقط یک بار قابل استفاده است.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('فهمیدم'))
                ]));
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return Scaffold(
          body: Center(
              child: FilledButton(
                  onPressed: _load,
                  child: const Text('بازیابی دوباره اطلاعات'))));
    }
    if (!_loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final p = _profile;
    final gifts = Progression.canTakeDaily(p, DateTime.now()) ||
        Progression.quests(p)
            .asMap()
            .keys
            .any((i) => Progression.canTakeQuest(p, i));
    final medals = p.seasonCoins > 0 ||
        League.values.any((l) => Progression.canTakeTier(p, l));
    final pages = [
      _lobby(gifts),
      LeaderboardScreen(profile: p, redeem: _redeem),
      RewardsScreen(p, _redeem, () => _tab(3)),
      ShopScreen(
          profile: p,
          onProfileUpdated: _persist,
          onBusy: (v) => setState(() => _busy = v))
    ];
    return Scaffold(
        body: SafeArea(
            child: Column(children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 2),
              child: _profileBar()),
          Expanded(
              child: KeyedSubtree(
                  key: ValueKey(_navIndex), child: pages[_navIndex]))
        ])),
        bottomNavigationBar: NavigationBar(
            height: 68,
            backgroundColor: AppTheme.surfaceDark,
            indicatorColor: AppTheme.turquoise.withValues(alpha: .22),
            selectedIndex: _navIndex,
            onDestinationSelected: _tab,
            destinations: [
              const NavigationDestination(
                  icon: Icon(Icons.home_rounded), label: 'خانه'),
              NavigationDestination(
                  icon: Badge(
                      isLabelVisible: medals,
                      child: const Icon(Icons.emoji_events_rounded)),
                  label: 'لیگ'),
              NavigationDestination(
                  icon: Badge(
                      isLabelVisible: gifts,
                      child: const Icon(Icons.redeem_rounded)),
                  label: 'جایزه‌ها'),
              const NavigationDestination(
                  icon: Icon(Icons.storefront_rounded), label: 'فروشگاه')
            ]));
  }

  Widget _profileBar() {
    final p = _profile;
    final color = switch (p.activeFrame) {
      'gold' => AppTheme.gold,
      'royal' => AppTheme.coral,
      'club' => const Color(0xFFCE94FF),
      _ => AppTheme.turquoise
    };
    return Row(children: [
      Expanded(
          child: InkWell(
              onTap: _busy ? null : _editProfileDialog,
              child: Row(children: [
                CircleAvatar(
                    backgroundColor: color,
                    radius: 22,
                    child: CircleAvatar(
                        radius: 19,
                        backgroundColor: AppTheme.surfaceDark,
                        child: Text(p.avatarEmoji))),
                const SizedBox(width: 10),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(p.name,
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w900),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      Text('سطح ${fa(p.level)} • ${fa(p.wins)} برد',
                          style: muted,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      Meter(p.levelProgress, color: color)
                    ]))
              ]))),
      const SizedBox(width: 12),
      Flexible(
          fit: FlexFit.loose,
          child: InkWell(
              onTap: () => _tab(3),
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(children: [
                    const Icon(Icons.monetization_on,
                        color: AppTheme.goldLight, size: 21),
                    Text(' ${fa(p.coins)}', style: gold),
                    const SizedBox(width: 10),
                    const Icon(Icons.diamond,
                        color: AppTheme.turquoise, size: 18),
                    Text(' ${fa(p.gems)}')
                  ]))))
    ]);
  }

  Widget _lobby(bool gifts) {
    final p = _profile;
    return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        children: [
          Row(children: [
            const Expanded(
                child: Text('دبرناخونه',
                    style:
                        TextStyle(fontSize: 24, fontWeight: FontWeight.w900))),
            IconButton(
                onPressed: _help,
                icon: const Icon(Icons.help_outline_rounded),
                tooltip: 'راهنمای بازی')
          ]),
          LeagueBanner(p, onTap: () => _tab(1)),
          if (gifts)
            Panel(
                onTap: () => _tab(2),
                inset: 10,
                accent: AppTheme.turquoise,
                child: const Row(children: [
                  Icon(Icons.redeem, color: AppTheme.turquoise),
                  SizedBox(width: 8),
                  Expanded(child: Text('جایزه‌ات آماده‌ست', style: gold)),
                  Icon(Icons.chevron_left_rounded)
                ])),
          Row(children: [
            const Expanded(child: Text('انتخاب میز', style: heading)),
            Text(
                OnlineRoomService.isOnlineEnabled
                    ? 'آنلاین و ربات'
                    : 'بازی با ربات',
                style: muted)
          ]),
          const SizedBox(height: 10),
          if (p.coins < 50) _training(),
          for (final room in RoomTier.allTiers) _room(room),
          if (p.coins >= 50) _training(),
        ]);
  }

  Widget _training() => Panel(
      onTap: () => _select(RoomTier.training),
      child: const Row(children: [
        Icon(Icons.school_outlined, color: AppTheme.turquoise),
        SizedBox(width: 10),
        Expanded(child: Text('تمرین رایگان')),
        Icon(Icons.chevron_left_rounded)
      ]));
  Widget _room(RoomTier r) {
    final locked = _profile.level < r.minLevel;
    final c = r.accentColor;
    return Panel(
        accent: c,
        onTap: () => _select(r),
        child: Row(children: [
          Medallion(r.icon, c, size: 52),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(r.title, style: heading.copyWith(color: c, fontSize: 17)),
                Text('دبرنا ${fa(r.fullHousePrize)} سکه', style: gold),
                Text('هر کارت ${fa(r.cardPrice)} • امتیاز ×${fa(r.factor)}',
                    style: muted)
              ])),
          if (locked)
            Column(children: [
              const Icon(Icons.lock_outline, size: 18),
              Text('سطح ${fa(r.minLevel)}', style: muted)
            ])
          else
            Icon(Icons.play_circle_fill_rounded, color: c, size: 38)
        ]));
  }
}
