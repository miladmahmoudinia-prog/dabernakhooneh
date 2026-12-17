import '../theme/scenery.dart';
import 'package:flutter/material.dart';
import '../engine/progression.dart';
import '../models/player_profile.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';
import 'leaderboard_screen.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen(this.p, this.redeem, this.openShop, {super.key});
  final PlayerProfile p;
  final Redeem redeem;
  final VoidCallback openShop;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final index = Progression.streakFor(p, now);
    final prize = Progression.daily(index, p.club);
    final ready = Progression.canTakeDaily(p, now);
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Row(children: [
        Treasure('chest', 54),
        SizedBox(width: 10),
        Expanded(child: Text('هدیه هفت روز پیاپی', style: heading))
      ]),
      const SizedBox(height: 10),
      Panel(
          feature: true,
          accent: AppTheme.gold,
          child: Column(children: [
            Row(children: [
              for (var i = 1; i <= 7; i++)
                Expanded(
                    child: Column(children: [
                  Icon(
                      i < index || i == index && !ready
                          ? Icons.check_circle_rounded
                          : i == 7
                              ? Icons.redeem_rounded
                              : Icons.circle_outlined,
                      color: i <= index ? AppTheme.goldLight : Colors.white38),
                  Text(fa(i), style: muted)
                ]))
            ]),
            const SizedBox(height: 14),
            Text('روز ${fa(index)} • ${loot(prize.coins, prize.gems)}',
                style: gold),
            const SizedBox(height: 8),
            FilledButton(
                onPressed: ready
                    ? () =>
                        redeem((p) => Progression.takeDaily(p, DateTime.now()))
                    : null,
                child:
                    Text(ready ? 'دریافت هدیه امروز' : 'هدیه امروز را گرفتی')),
            const Text(
                'هر روز سر بزن و هدیه را بگیر. با یک روز وقفه یا بعد از روز هفتم، از روز اول شروع می‌کنی.',
                style: muted,
                textAlign: TextAlign.center)
          ])),
      const Text('مأموریت‌های امروز', style: heading),
      const Text('تا نیمه‌شب در میزهای لیگ بازی کن.', style: muted),
      const SizedBox(height: 10),
      for (final (i, q) in Progression.quests(p).indexed)
        Panel(
            child: Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(q.title,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(loot(q.coins, q.gems), style: gold),
                Meter(q.count / q.goal)
              ])),
          const SizedBox(width: 12),
          if (Progression.canTakeQuest(p, i))
            FilledButton(
                onPressed: () => redeem((p) => Progression.takeQuest(p, i)),
                child: const Text('دریافت'))
          else if ((p.missionMask & (1 << i)) != 0)
            const Icon(Icons.check_circle, color: AppTheme.turquoise)
          else
            Text(fa('${q.count} / ${q.goal}'), textDirection: TextDirection.ltr)
        ])),
      Panel(
          onTap: p.club ? null : openShop,
          accent: AppTheme.gold,
          child: Text(
              p.club
                  ? 'باشگاه فعال است • سکه‌های دوبرابر در اعداد بالا حساب شده‌اند.'
                  : 'با عضویت در باشگاه، سکه‌های هدیه روزانه و مأموریت‌های بعدی دوبرابر می‌شود.  ‹',
              style: gold))
    ]);
  }
}
