import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../data/storm_risk_calculator.dart';

class StormTrendChart extends StatelessWidget {
  final List<StormHourlyPoint> points;

  const StormTrendChart({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.navy,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '72-HOUR RISK TREND',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.sectionLabel(Colors.white.withValues(alpha: 0.72)),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: c.info.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(AppRadii.chip),
                ),
                child: Text(
                  'HOURLY · 0–100',
                  style: AppTypography.caption(c.info),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 150,
            width: double.infinity,
            child: points.isEmpty
                ? Center(
                    child: Text(
                      'No hourly forecast points',
                      style: AppTypography.bodySmall(Colors.white.withValues(alpha: 0.6)),
                    ),
                  )
                : CustomPaint(
                    painter: _StormTrendPainter(points: points),
                  ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Now', style: AppTypography.caption(c.info)),
              Text('+24h', style: AppTypography.caption(Colors.white.withValues(alpha: 0.6))),
              Text('+48h', style: AppTypography.caption(Colors.white.withValues(alpha: 0.6))),
              Text('+72h', style: AppTypography.caption(Colors.white.withValues(alpha: 0.6))),
            ],
          ),
        ],
      ),
    );
  }
}

class _StormTrendPainter extends CustomPainter {
  final List<StormHourlyPoint> points;

  _StormTrendPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    // Reference band lines at 25, 50, 75
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..strokeWidth = 1;
    for (final level in [25.0, 50.0, 75.0]) {
      final y = size.height - (level / 100.0) * size.height;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final now = DateTime.now();
    var nowIndex = 0;
    for (var i = 0; i < points.length; i++) {
      if (!points[i].time.isBefore(DateTime(now.year, now.month, now.day, now.hour))) {
        nowIndex = i;
        break;
      }
    }

    final linePath = Path();
    final fillPath = Path();
    final dxStep = size.width / math.max(1, points.length - 1);

    for (var i = 0; i < points.length; i++) {
      final x = i * dxStep;
      final score = points[i].indicativeScore.clamp(0, 100) / 100.0;
      final y = size.height - score * (size.height - 8) - 4;
      if (i == 0) {
        linePath.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        linePath.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF38BDF8).withValues(alpha: 0.35),
          const Color(0xFF38BDF8).withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = const Color(0xFF38BDF8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, linePaint);

    // "NOW" vertical marker + dot
    final nowX = (nowIndex * dxStep).clamp(0.0, size.width);
    final nowScore = points[nowIndex].indicativeScore.clamp(0, 100) / 100.0;
    final nowY = size.height - nowScore * (size.height - 8) - 4;

    final nowLinePaint = Paint()
      ..color = const Color(0xFFF59E0B)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(nowX, 0), Offset(nowX, size.height), nowLinePaint);

    canvas.drawCircle(
      Offset(nowX, nowY),
      4.5,
      Paint()..color = const Color(0xFFF59E0B),
    );
    canvas.drawCircle(
      Offset(nowX, nowY),
      2.2,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _StormTrendPainter oldDelegate) =>
      oldDelegate.points != points;
}
