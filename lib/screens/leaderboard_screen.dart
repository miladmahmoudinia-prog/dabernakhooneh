import 'package:flutter/material.dart';
import '../models/player_profile.dart';
import '../theme/app_theme.dart';

class LeaderboardScreen extends StatelessWidget {
  final PlayerProfile profile;

  const LeaderboardScreen({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    final entries = <Map<String, dynamic>>[
      {'name': 'سهیل_کینگ', 'avatar': '👑', 'score': 2480, 'prize': '۳ میلیون تومن'},
      {'name': 'سارا_تهران', 'avatar': '👩🏻', 'score': 2190, 'prize': '۲ میلیون تومن'},
      {'name': 'کاوه_اصفهان', 'avatar': '🦁', 'score': 1950, 'prize': '۱ میلیون تومن'},
      {'name': 'مهسا_98', 'avatar': '🧕🏻', 'score': 1640, 'prize': '۵۰۰۰ سکه'},
      {'name': 'پویا_گیمر', 'avatar': '🎮', 'score': 1420, 'prize': '۳۰۰۰ سکه'},
      {'name': 'نازنین_م', 'avatar': '✨', 'score': 980, 'prize': '۱۵۰۰ سکه'},
      {
        'name': '${profile.name} (تو)',
        'avatar': profile.avatarEmoji,
        'score': profile.weeklyScore,
        'prize': 'ادامه بده!',
        'isMe': true,
      },
    ];

    entries.sort((a, b) => (b['score'] as int).compareTo(a['score'] as int));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF3A1C71), Color(0xFFD76D77)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: const Column(
            children: [
              Text('🏆 لیگ هفتگی دبرناخونه',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              SizedBox(height: 6),
              Text(
                'با هر برد در اتاق‌ها امتیاز لیگ بگیر و جزو ۳ نفر برتر هفته باش!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...List.generate(entries.length, (i) {
          final item = entries[i];
          final isMe = item['isMe'] == true;
          final rank = i + 1;
          final medal = rank == 1
              ? '🥇'
              : rank == 2
                  ? '🥈'
                  : rank == 3
                      ? '🥉'
                      : '#$rank';

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isMe
                  ? AppTheme.turquoise.withOpacity(0.18)
                  : AppTheme.surfaceDark,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isMe ? AppTheme.turquoise : Colors.white10,
                width: isMe ? 1.8 : 1,
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    medal,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: AppTheme.bgDark,
                  child: Text(item['avatar'] as String),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['name'] as String,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        'جایزه: ${item['prize']}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.goldLight,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${item['score']} امتیاز',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.turquoise,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
