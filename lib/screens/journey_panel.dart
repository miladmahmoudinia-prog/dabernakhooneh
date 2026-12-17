import 'package:flutter/material.dart';
import '../engine/journey.dart';
import '../theme/widgets.dart';
import '../theme/app_theme.dart';
import '../theme/scenery.dart';

class JourneyPanel extends StatelessWidget {
  const JourneyPanel(this.journey, {super.key});
  final Journey journey;
  @override
  Widget build(BuildContext context) {
    final step = journey.active;
    return Semantics(
        button: true,
        label: 'نمایش مراحل',
        child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: Ink(
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0x558FD3C9)),
                    gradient: const LinearGradient(
                        colors: [Color(0xFF0F252F), Color(0xFF104249)])),
                child: InkWell(
                    onTap: () => showPath(context),
                    child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                        child: Row(children: [
                          const Treasure('chest', 64),
                          const SizedBox(width: 9),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Row(children: [
                                  Expanded(
                                      child: Text(
                                          step == null
                                              ? 'صندوق باز شد'
                                              : fa(
                                                  'مرحله ${journey.cleared + 1} از ${Journey.length}'),
                                          style: gold)),
                                  if (step != null)
                                    Text(
                                        fa('${journey.count} / ${step.target}'),
                                        textDirection: TextDirection.ltr,
                                        style: muted),
                                  const Icon(Icons.chevron_left_rounded,
                                      color: AppTheme.goldLight, size: 19)
                                ]),
                                Text(
                                    step == null
                                        ? 'همهٔ مراحل را تمام کردی'
                                        : fa(step.description),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13)),
                                const SizedBox(height: 6),
                                Row(children: [
                                  for (var i = 0; i < Journey.length; i++)
                                    Expanded(
                                        child: Container(
                                            height: 6,
                                            margin: const EdgeInsets.symmetric(
                                                horizontal: 1.5),
                                            decoration: BoxDecoration(
                                                color: i < journey.cleared
                                                    ? AppTheme.turquoise
                                                    : i == journey.cleared
                                                        ? AppTheme.goldLight
                                                        : Colors.white12,
                                                borderRadius:
                                                    BorderRadius.circular(6))))
                                ])
                              ]))
                        ]))))));
  }

  void showPath(BuildContext context) {
    showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (ctx) => SafeArea(
            child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('مسیر ${journey.room.location}', style: heading),
                  const SizedBox(height: 4),
                  const Text(
                      'هر دست فقط برای مرحلهٔ فعلی همین میز حساب می‌شود. جایزه در پایان دست خودکار به حسابت می‌آید.',
                      style: muted,
                      textAlign: TextAlign.center),
                  const SizedBox(height: 14),
                  for (final (i, stage) in journey.steps.indexed)
                    Panel(
                        inset: 11,
                        feature: i == journey.cleared,
                        accent: i == journey.cleared
                            ? AppTheme.gold
                            : AppTheme.turquoise,
                        child: Row(children: [
                          CircleAvatar(
                              radius: 15,
                              backgroundColor: i == journey.cleared
                                  ? AppTheme.goldLight
                                  : AppTheme.bgDark,
                              child: i < journey.cleared
                                  ? const Icon(Icons.check_rounded,
                                      color: AppTheme.turquoise, size: 18)
                                  : Text(fa(i + 1),
                                      style: TextStyle(
                                          color: i == journey.cleared
                                              ? AppTheme.bgDark
                                              : AppTheme.textSecondary))),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(fa(stage.description),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13)),
                                Text(loot(stage.coins, stage.gems),
                                    style: gold),
                                if (i == journey.cleared)
                                  Meter(journey.count / stage.target)
                              ])),
                          if (i == Journey.length - 1)
                            const Treasure('chest', 46)
                          else if (i == journey.cleared)
                            Text(fa('${journey.count} / ${stage.target}'),
                                style: muted, textDirection: TextDirection.ltr)
                          else if (i > journey.cleared)
                            const Icon(Icons.lock_outline_rounded,
                                color: Colors.white38, size: 18)
                        ])),
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('بازگشت به میز'))
                ]))));
  }
}
