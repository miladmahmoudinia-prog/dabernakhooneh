import 'package:flutter/material.dart';

enum RoomTier {
  training('practice', 'میز تمرینی', 0, 0, 0, 0, 1, Color(0xFFA3B9EA),
      Icons.school_rounded),
  gathering('dorehami', 'دورهمی', 50, 75, 220, 1, 1, Color(0xFF52E1C5),
      Icons.local_cafe_rounded),
  hangout('patogh', 'پاتوق', 150, 225, 690, 2, 3, Color(0xFFFFCF61),
      Icons.local_fire_department_rounded),
  royal('shahneshin', 'شاه‌نشین', 400, 650, 1900, 3, 6, Color(0xFFFF977C),
      Icons.diamond_rounded);

  const RoomTier(
      this.id,
      this.title,
      this.cardPrice,
      this.linePrize,
      this.fullHousePrize,
      this.factor,
      this.minLevel,
      this.accentColor,
      this.icon);
  final String id, title;
  final int cardPrice, linePrize, fullHousePrize, factor, minLevel;
  final Color accentColor;
  final IconData icon;
  int get maxPlayers => practice ? 4 : 6;
  bool get practice => this == training;
  int get callMs => [3000, 2600, 2250, 1900][index];
  static const allTiers = [gathering, hangout, royal];
}
