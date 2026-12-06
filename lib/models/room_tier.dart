import 'package:flutter/material.dart';

class RoomTier {
  final String id;
  final String title;
  final String subtitle;
  final int cardPrice;
  final int linePrize;
  final int fullHousePrize;
  final int onlineCount;
  final Color accentColor;
  final String badge;

  const RoomTier({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.cardPrice,
    required this.linePrize,
    required this.fullHousePrize,
    required this.onlineCount,
    required this.accentColor,
    required this.badge,
  });

  static const List<RoomTier> allTiers = [
    RoomTier(
      id: 'dorehami',
      title: 'اتاق دورهمی',
      subtitle: 'مناسب شروع، صمیمی و پرسرعت',
      cardPrice: 50,
      linePrize: 75,
      fullHousePrize: 220,
      onlineCount: 142,
      accentColor: Color(0xFF2EC4B6),
      badge: 'پرطرفدار',
    ),
    RoomTier(
      id: 'patogh',
      title: 'اتاق پاتوق',
      subtitle: 'رقابت داغ با جایزه سکه‌ای بالا',
      cardPrice: 150,
      linePrize: 250,
      fullHousePrize: 750,
      onlineCount: 86,
      accentColor: Color(0xFFFFB703),
      badge: 'حرفه‌ای',
    ),
    RoomTier(
      id: 'shahneshin',
      title: 'اتاق شاه‌نشین VIP',
      subtitle: 'ویژه بازیکنان لیگ و امتیاز دوبل',
      cardPrice: 400,
      linePrize: 700,
      fullHousePrize: 2200,
      onlineCount: 38,
      accentColor: Color(0xFFE76F51),
      badge: 'VIP',
    ),
  ];
}
