import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../data/storm_risk_config.dart';

class SriLankaStormTrackCard extends StatefulWidget {
  final Color bandColor;
  final int scaledScore;
  final bool isSimulation;

  const SriLankaStormTrackCard({
    super.key,
    required this.bandColor,
    required this.scaledScore,
    required this.isSimulation,
  });

  @override
  State<SriLankaStormTrackCard> createState() => _SriLankaStormTrackCardState();
}

class _SriLankaStormTrackCardState extends State<SriLankaStormTrackCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: const Color(0xFF070D19),
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: widget.bandColor.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'SRI LANKA CROSSING CORRIDOR',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.sectionLabel(
                    Colors.white.withValues(alpha: 0.78),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: widget.bandColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(AppRadii.chip),
                ),
                child: Text(
                  widget.isSimulation ? 'SIMULATED TRACK' : 'BAY OF BENGAL',
                  style: AppTypography.caption(widget.bandColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.tile),
            child: SizedBox(
              height: 200,
              width: double.infinity,
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _SriLankaTrackPainter(
                        t: _controller.value,
                        bandColor: widget.bandColor,
                        intensity: (widget.scaledScore / 100.0).clamp(0.2, 1.0),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Dashed path shows indicative Bay of Bengal storm corridor toward Eastern Sri Lanka. ${StormRiskConfig.officialWarningNote}',
            style: AppTypography.caption(Colors.white.withValues(alpha: 0.65)),
          ),
        ],
      ),
    );
  }
}

class _SriLankaTrackPainter extends CustomPainter {
  final double t;
  final Color bandColor;
  final double intensity;

  _SriLankaTrackPainter({
    required this.t,
    required this.bandColor,
    required this.intensity,
  });

  // Simplified Sri Lanka coastline polygon in normalized [0..1]x[0..1]
  static const List<Offset> _slCoast = [
    Offset(0.32, 0.12), // Jaffna North
    Offset(0.36, 0.17),
    Offset(0.39, 0.25), // Mullaitivu
    Offset(0.43, 0.36), // Trincomalee
    Offset(0.47, 0.48), // Batticaloa
    Offset(0.49, 0.62), // Ampara / Nintavur
    Offset(0.47, 0.74), // Pottuvil
    Offset(0.40, 0.85), // Hambantota
    Offset(0.32, 0.88), // Matara / Galle
    Offset(0.25, 0.80), // Galle West
    Offset(0.23, 0.65), // Kalutara
    Offset(0.22, 0.54), // Colombo
    Offset(0.22, 0.40), // Puttalam
    Offset(0.25, 0.26), // Mannar
    Offset(0.28, 0.15),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // Dark radar background
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF05080F),
    );

    // Subtle grid
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = 1;
    for (var i = 1; i < 6; i++) {
      final x = size.width * (i / 6);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var i = 1; i < 4; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Sri Lanka landmass
    final slPath = Path();
    for (var i = 0; i < _slCoast.length; i++) {
      final p = Offset(_slCoast[i].dx * size.width, _slCoast[i].dy * size.height);
      if (i == 0) {
        slPath.moveTo(p.dx, p.dy);
      } else {
        slPath.lineTo(p.dx, p.dy);
      }
    }
    slPath.close();

    canvas.drawPath(slPath, Paint()..color = const Color(0xFF111827));
    canvas.drawPath(
      slPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // At-risk coastal user clusters (white dots)
    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.75);
    const clusters = [
      Offset(0.33, 0.18), // Jaffna
      Offset(0.41, 0.36), // Trincomalee
      Offset(0.45, 0.50), // Batticaloa
      Offset(0.46, 0.62), // Nintavur / Ampara
      Offset(0.24, 0.56), // Colombo
      Offset(0.28, 0.83), // Galle
    ];
    for (var cIdx = 0; cIdx < clusters.length; cIdx++) {
      final center = Offset(
        clusters[cIdx].dx * size.width,
        clusters[cIdx].dy * size.height,
      );
      canvas.drawCircle(
        center,
        14,
        Paint()
          ..color = bandColor.withValues(alpha: 0.14)
          ..style = PaintingStyle.fill,
      );
      for (var d = 0; d < 7; d++) {
        final ang = (d / 7) * math.pi * 2 + cIdx;
        final rad = 4.0 + (d % 3) * 3.5;
        canvas.drawCircle(
          center + Offset(math.cos(ang) * rad, math.sin(ang) * rad),
          1.4,
          dotPaint,
        );
      }
    }

    // Dashed forecast storm track from Bay of Bengal toward Eastern Sri Lanka
    final trackStart = Offset(size.width * 0.94, size.height * 0.30);
    final trackEnd = Offset(size.width * 0.45, size.height * 0.46);
    _drawDashedLine(
      canvas,
      trackStart,
      trackEnd,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..strokeWidth = 1.8,
    );

    // Impact zone marker box
    final boxRect = Rect.fromCenter(center: trackEnd, width: 92, height: 20);
    canvas.drawRect(boxRect, Paint()..color = Colors.black.withValues(alpha: 0.85));
    canvas.drawRect(
      boxRect,
      Paint()
        ..color = bandColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: 'CORRIDOR ZONE',
        style: TextStyle(
          color: bandColor,
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(boxRect.center.dx - tp.width / 2, boxRect.center.dy - tp.height / 2),
    );

    // Animated spinning cyclone spiral moving gently along the track
    final stormPos = Offset.lerp(
      Offset(size.width * 0.78, size.height * 0.35),
      Offset(size.width * 0.58, size.height * 0.42),
      0.5 + 0.5 * math.sin(t * math.pi * 2),
    )!;
    _drawCycloneSpiral(canvas, stormPos, 24, t * math.pi * 2 * (1.5 + intensity));
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    final total = (p2 - p1).distance;
    const dash = 6.0;
    const gap = 5.0;
    final dir = (p2 - p1) / total;
    var dist = 0.0;
    while (dist < total) {
      final start = p1 + dir * dist;
      final end = p1 + dir * math.min(dist + dash, total);
      canvas.drawLine(start, end, paint);
      dist += dash + gap;
    }
  }

  void _drawCycloneSpiral(Canvas canvas, Offset center, double maxR, double rot) {
    for (var arm = 0; arm < 3; arm++) {
      final path = Path();
      final baseAngle = rot + (arm * math.pi * 2 / 3);
      for (var i = 0; i <= 24; i++) {
        final f = i / 24.0;
        final r = 3.0 + f * maxR;
        final ang = baseAngle + f * math.pi * 1.9;
        final pt = center + Offset(math.cos(ang) * r, math.sin(ang) * r);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = (arm == 0 ? bandColor : Colors.white).withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawCircle(center, 3.5, Paint()..color = bandColor);
  }

  @override
  bool shouldRepaint(covariant _SriLankaTrackPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.bandColor != bandColor ||
      oldDelegate.intensity != intensity;
}
