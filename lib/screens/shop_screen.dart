import 'package:flutter/material.dart';
import '../models/player_profile.dart';
import '../theme/app_theme.dart';

class ShopScreen extends StatelessWidget {
  final PlayerProfile profile;
  final Future<void> Function(PlayerProfile) onProfileUpdated;

  const ShopScreen({
    super.key,
    required this.profile,
    required this.onProfileUpdated,
  });

  void _buyTestCoins(BuildContext context, int amount, String priceLabel) {
    // Ready to wire to Cafe Bazaar Poolakey IAP in production
    onProfileUpdated(profile.copyWith(coins: profile.coins + amount));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.emerald,
        content: Text('$amount سکه به حسابت اضافه شد! (حالت تست - $priceLabel)'),
      ),
    );
  }

  void _buyFrame(BuildContext context, String frameId, String title, int gemCost) {
    if (profile.unlockedFrames.contains(frameId)) {
      onProfileUpdated(profile.copyWith(activeFrame: frameId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('قاب $title فعال شد ✓')),
      );
      return;
    }
    if (profile.gems < gemCost) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الماس کافی نداری! 💎')),
      );
      return;
    }
    onProfileUpdated(
      profile.copyWith(
        gems: profile.gems - gemCost,
        activeFrame: frameId,
        unlockedFrames: [...profile.unlockedFrames, frameId],
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.gold,
        content: Text(
          'قاب $title خریداری و فعال شد! ✨',
          style: const TextStyle(color: AppTheme.bgDark),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'فروشگاه دبرناخونه',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 6),
        const Text(
          'سکه و قاب‌های ویژه (آماده اتصال به پرداخت درون‌برنامه‌ای کافه بازار)',
          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 16),
        _packTile(
          context,
          icon: '🪙',
          title: 'بسته برنزی — ۱,۰۰۰ سکه',
          subtitle: 'مناسب اتاق‌های دورهمی و پاتوق',
          price: '۱۹,۰۰۰ تومان',
          onTap: () => _buyTestCoins(context, 1000, '۱۹,۰۰۰ تومان'),
        ),
        _packTile(
          context,
          icon: '💰',
          title: 'بسته طلایی — ۵,۰۰۰ سکه',
          subtitle: 'محبوب‌ترین بسته + ۲۰٪ هدیه بیشتر',
          price: '۶۹,۰۰۰ تومان',
          onTap: () => _buyTestCoins(context, 5000, '۶۹,۰۰۰ تومان'),
        ),
        _packTile(
          context,
          icon: '👑',
          title: 'بسته شاه‌نشین — ۱۵,۰۰۰ سکه',
          subtitle: 'ویژه رقابت در لیگ هفتگی',
          price: '۱۶۹,۰۰۰ تومان',
          onTap: () => _buyTestCoins(context, 15000, '۱۶۹,۰۰۰ تومان'),
        ),
        const SizedBox(height: 20),
        const Text(
          'قاب‌های پروفایل (پرستیژ اتاق‌ها)',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        _frameTile(context, 'gold', 'قاب طلایی سلطنتی', 10, AppTheme.gold),
        _frameTile(context, 'royal', 'قاب آتشین VIP', 20, AppTheme.coral),
      ],
    );
  }

  Widget _packTile(
    BuildContext context, {
    required String icon,
    required String title,
    required String subtitle,
    required String price,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 30)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(subtitle,
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: onTap,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            child: Text(price, style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _frameTile(
    BuildContext context,
    String id,
    String title,
    int gemCost,
    Color color,
  ) {
    final unlocked = profile.unlockedFrames.contains(id);
    final active = profile.activeFrame == id;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 3),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
          OutlinedButton(
            onPressed: () => _buyFrame(context, id, title, gemCost),
            child: Text(
              active
                  ? 'فعال ✓'
                  : unlocked
                      ? 'انتخاب'
                      : '$gemCost 💎',
            ),
          ),
        ],
      ),
    );
  }
}
