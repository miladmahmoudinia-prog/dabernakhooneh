import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'app_theme.dart';

String fa(Object value) => value
    .toString()
    .replaceAllMapped(RegExp('[0-9]'), (m) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(m[0]!)]);

class Panel extends StatelessWidget {
  const Panel(
      {super.key,
      required this.child,
      this.accent = Colors.white24,
      this.onTap,
      this.inset = 14,
      this.feature = false});
  final Widget child;
  final Color accent;
  final VoidCallback? onTap;
  final double inset;
  final bool feature;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
          color: AppTheme.surfaceDark,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: Ink(
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: accent.withValues(alpha: feature ? 0.56 : .26)),
                  gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        Color.alphaBlend(
                            accent.withValues(alpha: feature ? 0.24 : .08),
                            AppTheme.surfaceDark),
                        const Color(0xFF0C202C)
                      ])),
              child: InkWell(
                  onTap: onTap,
                  child:
                      Padding(padding: EdgeInsets.all(inset), child: child)))));
}

class Meter extends StatelessWidget {
  const Meter(this.progress, {super.key, this.color = AppTheme.turquoise});
  final double progress;
  final Color color;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: progress.clamp(0, 1).toDouble()),
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeOutCubic,
          builder: (_, v, __) => LinearProgressIndicator(
              value: v,
              backgroundColor: const Color(0xFF25424B),
              color: color,
              minHeight: 7,
              borderRadius: BorderRadius.circular(6))));
}

const heading = TextStyle(fontSize: 18, fontWeight: FontWeight.w900);
const muted = TextStyle(fontSize: 12, color: AppTheme.textSecondary);
const gold = TextStyle(
    fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.goldLight);
const leagueColors = [
  Color(0xFFFFAD7F),
  Color(0xFFD8E5FF),
  AppTheme.goldLight,
  Color(0xFFFF81A9),
  Color(0xFF66F1FF)
];
String loot(int coins, int gems) => [
      if (coins > 0) '${fa(coins)} سکه',
      if (gems > 0) '${fa(gems)} الماس'
    ].join(' + ');

class Medallion extends StatelessWidget {
  const Medallion(this.icon, this.color, {super.key, this.size = 58});
  final IconData icon;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox.square(
      dimension: size,
      child: CustomPaint(
          painter: _Seal(color),
          child: Icon(icon, color: color, size: size * .48)));
}

class _Seal extends CustomPainter {
  const _Seal(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.width / 2;
    final path = Path();
    for (var i = 0; i < 32; i++) {
      final point = center +
          Offset.fromDirection(math.pi * i / 16, r * (i.isEven ? 1 : .86));
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [color, color.withValues(alpha: .16), color])
              .createShader(Offset.zero & size));
    canvas.drawCircle(center, r * .76, Paint()..color = AppTheme.bgDark);
    canvas.drawCircle(
        center,
        r * .69,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = color.withValues(alpha: .55));
  }

  @override
  bool shouldRepaint(_Seal oldDelegate) => oldDelegate.color != color;
}

void notice(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2)));
}
