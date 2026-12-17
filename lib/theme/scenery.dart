import 'package:flutter/material.dart';
import '../models/room_tier.dart';
import 'app_theme.dart';

extension Place on RoomTier {
  String get art => 'assets/art/room${practice ? 0 : index - 1}.webp';
  String get location => switch (this) {
        RoomTier.gathering || RoomTier.training => 'حیاط انار',
        RoomTier.hangout => 'بازار مسگرها',
        RoomTier.royal => 'تالار آینه'
      };
}

class Treasure extends StatelessWidget {
  final String item;
  final double size;
  const Treasure(this.item, this.size, {super.key});
  @override
  Widget build(BuildContext context) => Image.asset('assets/art/$item.webp',
      width: size, height: size, excludeFromSemantics: true);
}

class Backdrop extends StatelessWidget {
  const Backdrop(this.room, {super.key, required this.child, this.dim = .48});
  final RoomTier room;
  final Widget child;
  final double dim;
  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        Image.asset(room.art, fit: BoxFit.cover, excludeFromSemantics: true),
        DecoratedBox(
            decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
              AppTheme.bgDark.withValues(alpha: .88),
              AppTheme.bgDark.withValues(alpha: dim),
              AppTheme.bgDark.withValues(alpha: .88)
            ]))),
        child
      ]);
}

class GoldButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool locked;
  const GoldButton(this.label,
      {super.key, required this.onTap, this.locked = false});
  @override
  Widget build(BuildContext context) => DecoratedBox(
      decoration:
          BoxDecoration(borderRadius: BorderRadius.circular(20), boxShadow: [
        BoxShadow(
            color: locked ? Colors.black26 : const Color(0x32F9B249),
            blurRadius: 18,
            offset: const Offset(0, 6))
      ]),
      child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: Ink(
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: locked ? Colors.white24 : const Color(0xFFFFE9AE)),
                  gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: locked
                          ? const [Color(0xFF375560), Color(0xFF18333E)]
                          : const [
                              Color(0xFFFFEAB1),
                              Color(0xFFFFCA65),
                              Color(0xFFE7A039)
                            ])),
              child: InkWell(
                  onTap: onTap,
                  child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                    locked
                                        ? Icons.lock_outline_rounded
                                        : Icons.play_arrow_rounded,
                                    color:
                                        locked ? Colors.white : AppTheme.bgDark,
                                    size: 26),
                                const SizedBox(width: 8),
                                Text(label,
                                    style: TextStyle(
                                        color: locked
                                            ? Colors.white
                                            : AppTheme.bgDark,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 18))
                              ])))))));
}

// A miniature stack of the game's own three-row tickets.
class TicketStack extends StatelessWidget {
  final int count;
  final bool selected;
  const TicketStack(this.count, this.selected, {super.key});
  @override
  Widget build(BuildContext context) => AnimatedScale(
      scale: selected ? 1 : .88,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
              width: 58,
              height: 42,
              child: Stack(alignment: Alignment.center, children: [
                for (int i = count - 1; i >= 0; i--)
                  Transform.translate(
                      offset: Offset(0, 3.0 - 3 * i),
                      child: Transform.rotate(
                          angle: -.08 + .085 * i,
                          child: Container(
                              width: 46,
                              height: 25,
                              padding: const EdgeInsets.fromLTRB(2, 5, 2, 2),
                              decoration: BoxDecoration(
                                  color: i == 0
                                      ? (selected
                                          ? AppTheme.turquoise
                                          : AppTheme.textSecondary)
                                      : const Color(0xFF46717C),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                      color: AppTheme.bgDark, width: .7),
                                  boxShadow: const [
                                    BoxShadow(
                                        color: Colors.black38,
                                        offset: Offset(0, 2),
                                        blurRadius: 3)
                                  ]),
                              child: Column(children: [
                                for (int row = 0; row < 3; row++)
                                  Expanded(
                                      child: Row(children: [
                                    for (int j = 0; j < 9; j++)
                                      Expanded(
                                          child: Container(
                                              margin: const EdgeInsets.all(.35),
                                              color: (j + row * 2) % 9 % 2 == 0
                                                  ? AppTheme.bgDark
                                                  : Colors.white54))
                                  ]))
                              ]))))
              ]))));
}

class PlayerFace extends StatelessWidget {
  final String avatar;
  const PlayerFace(this.avatar, {super.key});
  @override
  Widget build(BuildContext context) => avatar == '😎'
      ? const Icon(Icons.person_rounded, size: 24, color: AppTheme.goldLight)
      : Text(avatar, style: const TextStyle(fontSize: 22));
}
