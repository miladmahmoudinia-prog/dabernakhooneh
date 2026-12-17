import 'package:flutter/material.dart';
import '../engine/journey.dart';
import '../engine/progression.dart';
import '../models/player_profile.dart';
import '../models/room_tier.dart';
import '../services/online_room_service.dart';
import '../theme/app_theme.dart';
import '../theme/scenery.dart';
import '../theme/widgets.dart';
import 'journey_panel.dart';

class TableGallery extends StatefulWidget {
  final PlayerProfile profile;
  final int selected;
  final ValueChanged<int> onChanged;
  final ValueChanged<RoomTier> select;
  final VoidCallback help, league;
  const TableGallery(this.profile, this.selected,
      {required this.onChanged,
      required this.select,
      required this.help,
      required this.league,
      super.key});
  @override
  State<TableGallery> createState() => _TableGalleryState();
}

class _TableGalleryState extends State<TableGallery> {
  late final PageController controller =
      PageController(initialPage: widget.selected);
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void go(int page) => controller.animateToPage(page,
      duration: const Duration(milliseconds: 360), curve: Curves.easeOutCubic);

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final league = League.at(p.weeklyScore);
    final rank = Progression.board(p).indexWhere((s) => s.me) + 1;
    return Center(
        child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: LayoutBuilder(builder: (_, box) {
              final heroHeight = (box.maxHeight - 300).clamp(207.0, 540.0);
              final room = RoomTier.allTiers[widget.selected];
              final locked = p.level < room.minLevel;
              return SingleChildScrollView(
                  child: Column(children: [
                Padding(
                    padding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
                    child: Row(children: [
                      Expanded(
                          child: InkWell(
                              onTap: widget.league,
                              child: Row(children: [
                                const Treasure('cup', 39),
                                const SizedBox(width: 8),
                                Expanded(
                                    child: Text(
                                        'لیگ ${league.title}  •  رتبه ${fa(rank)}',
                                        style: gold)),
                                const Icon(Icons.chevron_left_rounded,
                                    size: 18, color: AppTheme.goldLight)
                              ]))),
                      const SizedBox(width: 12),
                      IconButton(
                          onPressed: widget.help,
                          tooltip: 'راهنمای بازی',
                          icon: const Icon(Icons.help_outline_rounded,
                              color: AppTheme.textSecondary))
                    ])),
                SizedBox(
                    height: heroHeight,
                    child: PageView.builder(
                        controller: controller,
                        itemCount: RoomTier.allTiers.length,
                        onPageChanged: widget.onChanged,
                        itemBuilder: (_, index) => _scene(index))),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (final (i, r) in RoomTier.allTiers.indexed)
                    Semantics(
                        button: true,
                        selected: i == widget.selected,
                        label: r.location,
                        child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => go(i),
                            child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 12, horizontal: 4),
                                child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    height: 5,
                                    width: i == widget.selected ? 28 : 7,
                                    decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(4),
                                        color: i == widget.selected
                                            ? AppTheme.goldLight
                                            : Colors.white24)))))
                ]),
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          JourneyPanel(Journey(p, room)),
                          const SizedBox(height: 14),
                          GoldButton(
                              locked
                                  ? 'باز شدن در سطح ${fa(room.minLevel)}'
                                  : 'انتخاب کارت  •  از ${fa(room.cardPrice)} سکه',
                              locked: locked,
                              onTap: () => widget.select(room)),
                          Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                TextButton.icon(
                                    icon: const Icon(Icons.school_outlined,
                                        size: 18),
                                    onPressed: () =>
                                        widget.select(RoomTier.training),
                                    label: const Text('تمرین رایگان')),
                                Flexible(
                                    child: Text(
                                        OnlineRoomService.isOnlineEnabled
                                            ? 'آنلاین و ربات'
                                            : 'بازی با ربات',
                                        style: muted))
                              ])
                        ]))
              ]));
            })));
  }

  Widget _scene(int i) {
    final room = RoomTier.allTiers[i];
    final locked = widget.profile.level < room.minLevel;
    return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Container(
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                    color: AppTheme.goldLight.withValues(alpha: .62),
                    width: 1.2)),
            clipBehavior: Clip.antiAlias,
            child: Stack(fit: StackFit.expand, children: [
              GestureDetector(
                  onTap: () => widget.select(room),
                  child: Stack(fit: StackFit.expand, children: [
                    Image.asset(room.art,
                        fit: BoxFit.cover, excludeFromSemantics: true),
                    const DecoratedBox(
                        decoration: BoxDecoration(
                            gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                          Color(0x53000B13),
                          Colors.transparent,
                          Color(0x12000B13),
                          Color(0xF500101B)
                        ],
                                stops: [
                          0,
                          .22,
                          .46,
                          1
                        ]))),
                    Positioned(
                        top: 12,
                        right: 12,
                        child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                color: const Color(0xD9081B24),
                                border: Border.all(color: Colors.white24)),
                            child: Row(children: [
                              if (locked)
                                const Icon(Icons.lock_rounded,
                                    size: 15, color: AppTheme.goldLight),
                              Text('  ${room.location}  ', style: gold)
                            ]))),
                    Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                            padding: const EdgeInsets.fromLTRB(10, 0, 10, 14),
                            child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(room.title,
                                          style: const TextStyle(
                                              fontSize: 34,
                                              height: 1.5,
                                              fontWeight: FontWeight.w900,
                                              color: Color(0xFFFFF1C9),
                                              shadows: [
                                                Shadow(
                                                    color: Colors.black,
                                                    blurRadius: 9,
                                                    offset: Offset(0, 2))
                                              ])),
                                      Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Treasure('coin', 22),
                                            const SizedBox(width: 5),
                                            Text(
                                                'دبرنا ${fa(room.fullHousePrize)} سکه',
                                                style: gold),
                                            const Text('   •   ', style: muted),
                                            Text(
                                                'امتیاز لیگ ×${fa(room.factor)}',
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 13))
                                          ])
                                    ]))))
                  ])),
              if (i > 0) _arrow(true, i - 1),
              if (i < RoomTier.allTiers.length - 1) _arrow(false, i + 1)
            ])));
  }

  Widget _arrow(bool back, int to) => Align(
      alignment: back ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
          padding: const EdgeInsets.all(6),
          child: IconButton.filled(
              onPressed: () => go(to),
              tooltip: back ? 'میز قبلی' : 'میز بعدی',
              style: IconButton.styleFrom(
                  backgroundColor: const Color(0xBB061A23),
                  foregroundColor: AppTheme.goldLight,
                  side: const BorderSide(color: Colors.white38)),
              icon: Icon(
                  back
                      ? Icons.chevron_right_rounded
                      : Icons.chevron_left_rounded,
                  size: 28))));
}
