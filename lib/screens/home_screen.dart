import 'package:flutter/material.dart';
import '../models/player_profile.dart';
import '../models/room_tier.dart';
import '../services/online_room_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'leaderboard_screen.dart';
import 'matchmaking_screen.dart';
import 'shop_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  PlayerProfile _profile = PlayerProfile.initial();
  int _navIndex = 0;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await StorageService.loadProfile();
    if (!mounted) return;
    setState(() {
      _profile = p;
      _loaded = true;
    });
  }

  Future<void> _updateProfile(PlayerProfile updated) async {
    setState(() => _profile = updated);
    await StorageService.saveProfile(updated);
  }

  void _claimDailyReward() {
    if (!_profile.canClaimDaily) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('جایزه امروزت رو قبلاً گرفتی! فردا برگرد 🎁')),
      );
      return;
    }
    final now = DateTime.now();
    final todayKey = '${now.year}-${now.month}-${now.day}';
    _updateProfile(
      _profile.copyWith(
        coins: _profile.coins + 150,
        gems: _profile.gems + 2,
        lastDailyClaim: todayKey,
      ),
    );
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('🎁 جایزه روزانه دبرناخونه', textAlign: TextAlign.center),
        content: const Text(
          '۱۵۰ سکه + ۲ الماس به حسابت اضافه شد!\nهر روز سر بزن تا جایزه‌های بزرگ‌تر بگیری.',
          textAlign: TextAlign.center,
        ),
        actions: [
          Center(
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('عالیه!'),
            ),
          ),
        ],
      ),
    );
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('ویرایش پروفایل'),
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
                        color: active ? AppTheme.turquoise.withOpacity(0.25) : AppTheme.bgDark,
                        border: Border.all(
                          color: active ? AppTheme.turquoise : Colors.transparent,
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
                    _profile.copyWith(name: newName, avatarEmoji: selectedAvatar),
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

  void _openCardSelectionSheet(RoomTier room) {
    int selectedCards = 1;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final totalCost = room.cardPrice * selectedCards;
          final canAfford = _profile.coins >= totalCost;

          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  room.title,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'تعداد کارتت رو انتخاب کن (کارت بیشتر = شانس برد بالاتر!)',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [1, 2, 3, 4].map((count) {
                    final active = selectedCards == count;
                    return GestureDetector(
                      onTap: () => setSheetState(() => selectedCards = count),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 68,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: active ? room.accentColor.withOpacity(0.22) : AppTheme.bgDark,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: active ? room.accentColor : Colors.white12,
                            width: 2,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '$count کارت',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${room.cardPrice * count} 🪙',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.goldLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('جایزه خط اول: ${room.linePrize} 🪙',
                        style: const TextStyle(fontSize: 13)),
                    Text('جایزه دبرنا کامل: ${room.fullHousePrize} 🪙',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.gold,
                          fontWeight: FontWeight.w700,
                        )),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: canAfford
                        ? () async {
                            Navigator.pop(ctx);
                            await _updateProfile(
                              _profile.copyWith(coins: _profile.coins - totalCost),
                            );
                            if (!mounted) return;
                            final updated = await Navigator.push<PlayerProfile>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MatchmakingScreen(
                                  room: room,
                                  cardCount: selectedCards,
                                  profile: _profile,
                                ),
                              ),
                            );
                            if (updated != null) {
                              await _updateProfile(updated);
                            }
                          }
                        : null,
                    child: Text(
                      canAfford
                          ? 'ورود به اتاق ($totalCost سکه)'
                          : 'سکه کافی نداری! (برو فروشگاه)',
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

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final pages = [
      _buildLobbyTab(),
      LeaderboardScreen(profile: _profile),
      ShopScreen(
        profile: _profile,
        onProfileUpdated: _updateProfile,
      ),
    ];

    return Scaffold(
      body: SafeArea(child: pages[_navIndex]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: AppTheme.surfaceDark,
        indicatorColor: AppTheme.turquoise.withOpacity(0.22),
        selectedIndex: _navIndex,
        onDestinationSelected: (i) => setState(() => _navIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_rounded),
            label: 'دبرناخونه',
          ),
          NavigationDestination(
            icon: Icon(Icons.emoji_events_rounded),
            label: 'لیگ هفتگی',
          ),
          NavigationDestination(
            icon: Icon(Icons.storefront_rounded),
            label: 'فروشگاه',
          ),
        ],
      ),
    );
  }

  Widget _buildLobbyTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        _buildTopProfileBar(),
        const SizedBox(height: 16),
        _buildDailyBanner(),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'اتاق‌های آنلاین دبرنا',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.emerald.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.circle,
                    size: 8,
                    color: OnlineRoomService.isOnlineEnabled
                        ? AppTheme.turquoise
                        : AppTheme.gold,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    OnlineRoomService.isOnlineEnabled
                        ? 'سرور آنلاین متصل'
                        : 'آماده شروع بازی',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...RoomTier.allTiers.map(_buildRoomCard),
      ],
    );
  }

  Widget _buildTopProfileBar() {
    final borderColor = _profile.activeFrame == 'gold'
        ? AppTheme.gold
        : _profile.activeFrame == 'royal'
            ? AppTheme.coral
            : AppTheme.turquoise;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: _editProfileDialog,
            child: Container(
              width: 50,
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppTheme.bgDark,
                shape: BoxShape.circle,
                border: Border.all(color: borderColor, width: 2.5),
              ),
              child: Text(_profile.avatarEmoji, style: const TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: _editProfileDialog,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          _profile.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.edit, size: 14, color: AppTheme.textSecondary),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'سطح ${_profile.level} • ${_profile.wins} برد',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          _currencyChip('🪙', '${_profile.coins}', AppTheme.gold),
          const SizedBox(width: 8),
          _currencyChip('💎', '${_profile.gems}', AppTheme.turquoise),
        ],
      ),
    );
  }

  Widget _currencyChip(String icon, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.bgDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withOpacity(0.45)),
      ),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 4),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1F3B73), Color(0xFF1B5E63)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.turquoise.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          const Text('🎁', style: TextStyle(fontSize: 34)),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'جایزه روزانه دبرناخونه',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                SizedBox(height: 2),
                Text(
                  '۱۵۰ سکه + ۲ الماس رایگان هر ۲۴ ساعت',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: _claimDailyReward,
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  _profile.canClaimDaily ? AppTheme.gold : Colors.white24,
              foregroundColor:
                  _profile.canClaimDaily ? AppTheme.bgDark : Colors.white70,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            child: Text(_profile.canClaimDaily ? 'دریافت' : 'گرفتی ✓'),
          ),
        ],
      ),
    );
  }

  Widget _buildRoomCard(RoomTier room) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: room.accentColor.withOpacity(0.4)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _openCardSelectionSheet(room),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: room.accentColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      room.badge,
                      style: TextStyle(
                        color: room.accentColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '👥 اتاق ${room.maxPlayers} نفره',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                room.title,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                room.subtitle,
                style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'هر کارت: ${room.cardPrice} 🪙',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    'جایزه کل: ${room.fullHousePrize} 🪙',
                    style: const TextStyle(
                      color: AppTheme.gold,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.arrow_forward_ios_rounded,
                      size: 16, color: room.accentColor),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
