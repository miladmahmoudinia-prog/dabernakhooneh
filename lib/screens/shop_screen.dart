import '../theme/scenery.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/player_profile.dart';
import '../services/bazaar_service.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';

class ShopScreen extends StatefulWidget {
  final PlayerProfile profile;
  final Future<void> Function(PlayerProfile) onProfileUpdated;
  final ValueChanged<bool> onBusy;
  const ShopScreen(
      {super.key,
      required this.profile,
      required this.onProfileUpdated,
      required this.onBusy});
  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  final _bazaar = BazaarService();
  Map<String, String> _prices = {};
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    if (BazaarService.enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _sync();
      });
    }
  }

  @override
  void dispose() {
    unawaited(_bazaar.close());
    super.dispose();
  }

  Future<void> _run(Future<void> Function() task) async {
    if (_busy) return;
    widget.onBusy(true);
    setState(() => _busy = true);
    try {
      await task();
    } catch (error) {
      if (!mounted) return;
      final cancelled =
          error is PlatformException && error.code == 'PURCHASE_CANCELLED';
      notice(
          context,
          cancelled
              ? 'خرید لغو شد.'
              : 'عملیات کامل نشد. اینترنت و بازار را بررسی کن و بازیابی خرید را بزن.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        widget.onBusy(false);
      }
    }
  }

  void _sync() => _run(() async {
        final old = widget.profile;
        final p = await _bazaar.restore(old, widget.onProfileUpdated);
        if (!mounted) return;
        if (p.coins > old.coins || p.club && !old.club) {
          notice(context, 'خرید قبلی بازیابی شد.');
        }
        _prices = await _bazaar.prices();
      });

  void _buy(Product product) => _run(() async {
        final before = widget.profile;
        final after =
            await _bazaar.buy(before, product, widget.onProfileUpdated);
        if (!mounted) return;
        if (after == before) {
          notice(context, 'این خرید قبلاً ثبت شده.');
          return;
        }
        await showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
                    title: const Text('خرید موفق', textAlign: TextAlign.center),
                    content: Text(
                        product == Product.club
                            ? 'باشگاه و قاب ویژه فعال شدند.'
                            : fa(
                                '${product.coins} سکه اضافه شد.\nموجودی جدید ${after.coins} سکه'),
                        textAlign: TextAlign.center),
                    actions: [
                      Center(
                          child: FilledButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('باشه')))
                    ]));
      });
  void _frame(String id, int price) => _run(() async {
        final p = widget.profile;
        final owned = p.unlockedFrames.contains(id) || id == 'club' && p.club;
        if (!owned && p.gems < price) {
          notice(context, 'از بخش جایزه‌ها الماس بگیر.');
          return;
        }
        await widget.onProfileUpdated(owned
            ? p.copyWith(activeFrame: id)
            : p.copyWith(
                activeFrame: id,
                gems: p.gems - price,
                unlockedFrames: [...p.unlockedFrames, id]));
        if (mounted) notice(context, 'قاب جدید فعال شد.');
      });

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('فروشگاه دبرناخونه', style: heading),
      const SizedBox(height: 10),
      if (_busy) const LinearProgressIndicator(),
      if (!BazaarService.enabled)
        const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(
                'خرید ریالی در این نسخه فعال نیست. با الماس‌های بازی می‌تونی قاب بگیری.',
                style: muted)),
      Panel(
          feature: true,
          accent: AppTheme.gold,
          child: Column(children: [
            ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                    height: 100,
                    child: Stack(fit: StackFit.expand, children: [
                      Image.asset('assets/art/room2.webp', fit: BoxFit.cover),
                      const ColoredBox(color: Colors.black38),
                      const Center(child: Treasure('cup', 82))
                    ]))),
            const SizedBox(height: 8),
            const Text('باشگاه دبرناخونه', style: heading),
            const Text('عضویت دائمی • یک بار خرید', style: gold),
            const SizedBox(height: 8),
            const Text(
                'سکه‌های هدیه روزانه و مأموریت‌هایی که بعد از عضویت می‌گیری دوبرابر می‌شوند. قاب بنفش هم برای توست.',
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            if (p.club)
              const Text('عضویت فعال است', style: gold)
            else
              _button(Product.club)
          ])),
      for (final item in Product.values.skip(1))
        Panel(
            child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  const Treasure('coin', 22),
                  const SizedBox(width: 5),
                  Text(item.title)
                ]),
                Text('${fa(item.coins)} سکه', style: gold)
              ]),
              _button(item)
            ])),
      if (BazaarService.enabled)
        TextButton.icon(
            onPressed: _busy ? null : _sync,
            icon: const Icon(Icons.sync),
            label: const Text('بازیابی خرید و دریافت قیمت بازار')),
      const Text(
          'سکه‌ها و جایزه‌ها فقط داخل بازی کاربرد دارند و قابل برداشت نیستند. موجودی روی همین گوشی ذخیره می‌شود.',
          style: muted),
      const SizedBox(height: 16),
      const Text('قاب‌های من', style: heading),
      const SizedBox(height: 8),
      for (final (id, title, price, color) in [
        ('classic', 'فیروزه‌ای', 0, AppTheme.turquoise),
        ('gold', 'سلطنتی', 10, AppTheme.goldLight),
        ('royal', 'آتشین', 20, AppTheme.coral),
        if (p.club) ('club', 'باشگاه', 0, const Color(0xFFCE94FF))
      ])
        Panel(
            accent: color,
            child: Row(children: [
              CircleAvatar(
                  backgroundColor: color,
                  radius: 21,
                  child: CircleAvatar(
                      radius: 18,
                      backgroundColor: AppTheme.bgDark,
                      child: PlayerFace(p.avatarEmoji))),
              const SizedBox(width: 10),
              Expanded(child: Text(title)),
              OutlinedButton(
                  onPressed: _busy || p.activeFrame == id
                      ? null
                      : () => _frame(id, price),
                  child: Text(p.activeFrame == id
                      ? 'فعال'
                      : p.unlockedFrames.contains(id) || price == 0
                          ? 'انتخاب'
                          : '${fa(price)} الماس'))
            ]))
    ]);
  }

  Widget _button(Product product) {
    final price = _prices[product.id];
    return ElevatedButton(
        onPressed: price == null || _busy ? null : () => _buy(product),
        child: Text(price ?? (_busy ? 'در حال بررسی' : 'ناموجود')));
  }
}
