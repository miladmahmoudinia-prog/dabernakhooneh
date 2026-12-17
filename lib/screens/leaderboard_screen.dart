import '../theme/scenery.dart';
import 'package:flutter/material.dart';
import '../engine/progression.dart';
import '../models/player_profile.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';

typedef Redeem = void Function(PlayerProfile Function(PlayerProfile));

class LeagueBanner extends StatelessWidget {
  const LeagueBanner(this.p, {super.key, this.onTap});
  final PlayerProfile p;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final l = League.at(p.weeklyScore), next = l.next;
    final color = leagueColors[l.index];
    final rank = Progression.board(p).indexWhere((e) => e.me) + 1;
    return Panel(
        accent: color,
        feature: true,
        onTap: onTap,
        child: Row(children: [
          const Treasure('cup', 78),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('لیگ ${l.title}  •  رتبه ${fa(rank)}',
                    style: heading.copyWith(color: color, fontSize: 16)),
                Text('${fa(p.weeklyScore)} امتیاز این هفته', style: muted),
                Meter(
                    next == null
                        ? 1
                        : (p.weeklyScore - l.threshold) /
                            (next.threshold - l.threshold),
                    color: color),
                Text(
                    next == null
                        ? 'بالاترین لیگ • برای سکو رقابت کن'
                        : '${fa(next.threshold - p.weeklyScore)} امتیاز تا ${next.title}',
                    style: muted),
              ])),
          if (onTap != null) const Icon(Icons.chevron_left_rounded)
        ]));
  }
}

class LeaderboardScreen extends StatelessWidget {
  final PlayerProfile profile;
  final Redeem redeem;
  const LeaderboardScreen(
      {super.key, required this.profile, required this.redeem});
  @override
  Widget build(BuildContext context) {
    final p = profile;
    final board = Progression.board(p);
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('جام هفتگی دبرناخونه', style: heading),
      const SizedBox(height: 10),
      LeagueBanner(p),
      if (p.seasonCoins > 0)
        Panel(
            accent: AppTheme.gold,
            child: Column(children: [
              Text(fa('هفته قبل • ${p.lastSeason}')),
              Text(loot(p.seasonCoins, p.seasonGems), style: gold),
              FilledButton(
                  onPressed: () => redeem(Progression.takeSeason),
                  child: const Text('دریافت جوایز ذخیره‌شده'))
            ])),
      const Text('مسیر صعود', style: heading),
      const Text(
          'هر دست ۲۰ امتیاز، خط اول ۳۰ و دبرنا ۸۰ امتیاز اضافه دارد. ضریب میز روی مجموع حساب می‌شود.',
          style: muted),
      const SizedBox(height: 10),
      Panel(
          inset: 10,
          child:
              Column(children: [for (final l in League.values) _step(p, l)])),
      const Text('رده‌بندی با حریفان رایانه‌ای', style: heading),
      const Text(
          'رقابت محلی است. امتیاز ربات‌ها هر روز بیشتر می‌شود. در امتیاز برابر تو جلوتر هستی. جمعه شب سکوها مشخص می‌شوند و شنبه همه از برنز شروع می‌کنند.',
          style: muted),
      const SizedBox(height: 10),
      for (final (i, e) in board.indexed) _standing(i + 1, e)
    ]);
  }

  Widget _step(PlayerProfile p, League l) {
    final can = Progression.canTakeTier(p, l);
    final locked = p.weeklyScore < l.threshold;
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Medallion(locked ? Icons.lock_outline : Icons.star_rounded,
              leagueColors[l.index],
              size: 40),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('${l.title}  •  ${fa(l.threshold)}',
                    style: TextStyle(
                        color: leagueColors[l.index],
                        fontWeight: FontWeight.w800)),
                Text(l.index == 0 ? 'شروع هفته' : loot(l.coins, l.gems),
                    style: muted)
              ])),
          if (can)
            FilledButton(
                onPressed: () => redeem((p) => Progression.takeTier(p, l)),
                child: const Text('دریافت'))
          else if (!locked)
            const Icon(Icons.check_circle, color: AppTheme.turquoise)
        ]));
  }

  Widget _standing(int rank, Standing e) {
    final prize = Progression.podium(rank);
    return Panel(
        accent: e.me ? AppTheme.turquoise : Colors.white24,
        feature: e.me,
        inset: 12,
        child: Row(children: [
          SizedBox(width: 30, child: Text(fa(rank), style: gold)),
          Icon(e.me ? Icons.person : Icons.smart_toy_outlined, size: 18),
          const SizedBox(width: 8),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(e.me ? '${e.name} (تو)' : e.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                if (rank <= 3) Text(loot(prize.coins, prize.gems), style: gold)
              ])),
          Text(fa(e.score),
              style: heading.copyWith(color: AppTheme.turquoise, fontSize: 16))
        ]));
  }
}
