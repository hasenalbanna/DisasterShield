import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../data/storm_risk_calculator.dart';
import '../../data/storm_risk_config.dart';

class StormVortexGlobe extends StatefulWidget {
  final StormRiskAssessment assessment;
  final Color bandColor;
  final String bandLabel;
  final String updatedLabel;
  final String locationLabel;

  const StormVortexGlobe({
    super.key,
    required this.assessment,
    required this.bandColor,
    required this.bandLabel,
    required this.updatedLabel,
    required this.locationLabel,
  });

  @override
  State<StormVortexGlobe> createState() => _StormVortexGlobeState();
}

class _StormVortexGlobeState extends State<StormVortexGlobe>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _userYawOffset = 0.0;
  double _userPitch = 0.38;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.assessment;
    // Spin speed scales with wind gust & risk score
    final speedMultiplier = 1.0 + (a.scaledScore / 100.0) * 1.6;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: const Color(0xFF070D19),
        borderRadius: BorderRadius.circular(AppRadii.hero),
        border: Border.all(color: widget.bandColor.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Terminal top bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: widget.bandColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        '3D STORM VORTEX · SIGNAL FIELD',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.sectionLabel(
                          Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: widget.bandColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(AppRadii.chip),
                  border: Border.all(color: widget.bandColor),
                ),
                child: Text(
                  widget.bandLabel,
                  style: AppTypography.tileLabel(widget.bandColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Interactive 3D Rolling Storm Sphere + HUD overlay
          GestureDetector(
            onPanUpdate: (details) {
              setState(() {
                _userYawOffset += details.delta.dx * 0.01;
                _userPitch = (_userPitch + details.delta.dy * 0.008).clamp(-1.1, 1.1);
              });
            },
            child: SizedBox(
              height: 230,
              width: double.infinity,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        final yaw =
                            _controller.value * 2 * math.pi * speedMultiplier +
                                _userYawOffset;
                        return CustomPaint(
                          size: const Size(double.infinity, 230),
                          painter: _StormVortexPainter(
                            yaw: yaw,
                            pitch: _userPitch,
                            accentColor: widget.bandColor,
                            intensity: (a.scaledScore / 100.0).clamp(0.15, 1.0),
                          ),
                        );
                      },
                    ),
                  ),
                  // Top-left live telemetry HUD
                  Positioned(
                    left: 0,
                    top: 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${a.scaledScore}',
                          style: AppTypography.title(Colors.white).copyWith(
                            fontSize: 40,
                            height: 1.0,
                          ),
                        ),
                        Text(
                          StormRiskConfig.indicativeScoreLabel,
                          style: AppTypography.caption(
                            Colors.white.withValues(alpha: 0.75),
                          ),
                        ),
                        Text(
                          'based on ${StormRiskConfig.activeSignalCount} of ${StormRiskConfig.totalSignalCount} signals',
                          style: AppTypography.caption(widget.bandColor),
                        ),
                      ],
                    ),
                  ),
                  // Bottom-right drag hint & telemetry
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'GUST ${a.peakGust24hKmh.round()} km/h · ${a.currentPressureHpa.round()} hPa',
                          style: AppTypography.caption(
                            Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                        Text(
                          'Drag sphere to rotate',
                          style: AppTypography.caption(
                            Colors.white.withValues(alpha: 0.45),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.chip),
            child: LinearProgressIndicator(
              value: a.scaledScore / 100.0,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation<Color>(widget.bandColor),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  widget.locationLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption(Colors.white.withValues(alpha: 0.72)),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                widget.updatedLabel,
                style: AppTypography.caption(widget.bandColor),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StormVortexPainter extends CustomPainter {
  final double yaw;
  final double pitch;
  final Color accentColor;
  final double intensity;

  _StormVortexPainter({
    required this.yaw,
    required this.pitch,
    required this.accentColor,
    required this.intensity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final radius = math.min(size.width, size.height) * 0.42;

    // Soft radial glow behind the 3D vortex
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accentColor.withValues(alpha: 0.22 * intensity),
          const Color(0xFF38BDF8).withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: radius * 1.35));
    canvas.drawCircle(Offset(cx, cy), radius * 1.35, glowPaint);

    // Draw 3D rolling toroidal / spherical spiral ribbons (matching trading-terminal vortex look)
    const int ringCount = 18;
    const int steps = 48;
    final cosP = math.cos(pitch);
    final sinP = math.sin(pitch);

    for (var r = 0; r < ringCount; r++) {
      final phiOffset = (r / ringCount) * math.pi * 2;
      final path = Path();
      var started = false;

      for (var s = 0; s <= steps; s++) {
        final t = (s / steps) * math.pi * 2;
        // Swirl longitude + latitude into a 3D rolling storm torus-sphere
        final lat = math.sin(t + phiOffset * 0.5) * 1.15;
        final lon = t + yaw + phiOffset + math.sin(t * 2) * 0.25 * intensity;

        final x0 = math.cos(lat) * math.cos(lon);
        final y0 = math.sin(lat);
        final z0 = math.cos(lat) * math.sin(lon);

        // Apply pitch rotation around X axis
        final y1 = y0 * cosP - z0 * sinP;
        final z1 = y0 * sinP + z0 * cosP;

        // Perspective depth factor
        final depth = (z1 + 1.4) / 2.4;
        final sx = cx + x0 * radius * (0.85 + 0.15 * depth);
        final sy = cy + y1 * radius * (0.85 + 0.15 * depth);

        if (!started) {
          path.moveTo(sx, sy);
          started = true;
        } else {
          path.lineTo(sx, sy);
        }
      }

      final isHighlight = r % 5 == 0;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isHighlight ? 1.3 : 0.7
        ..color = (isHighlight ? accentColor : Colors.white)
            .withValues(alpha: isHighlight ? 0.55 : 0.16);
      canvas.drawPath(path, paint);
    }

    // Center storm eye ring
    final eyePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = accentColor.withValues(alpha: 0.75);
    canvas.drawCircle(Offset(cx, cy), radius * 0.16, eyePaint);
    canvas.drawCircle(
      Offset(cx, cy),
      4.0,
      Paint()..color = accentColor,
    );
  }

  @override
  bool shouldRepaint(covariant _StormVortexPainter oldDelegate) =>
      oldDelegate.yaw != yaw ||
      oldDelegate.pitch != pitch ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.intensity != intensity;
}
