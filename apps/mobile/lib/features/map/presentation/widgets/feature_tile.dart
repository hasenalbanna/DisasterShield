import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';

class FeatureTile extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color iconColor;
  final Color tintColor;
  final int index;
  final bool isSos;
  final VoidCallback onTap;

  const FeatureTile({
    super.key,
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.tintColor,
    required this.index,
    this.isSos = false,
    required this.onTap,
  });

  @override
  State<FeatureTile> createState() => _FeatureTileState();
}

class _FeatureTileState extends State<FeatureTile> {
  bool _pressed = false;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: 50 * widget.index), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 260),
      opacity: _visible ? 1.0 : 0.0,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        offset: _visible ? Offset.zero : const Offset(0, 0.12),
        child: AnimatedScale(
          duration: const Duration(milliseconds: 110),
          scale: _pressed ? 0.95 : 1.0,
          child: Semantics(
            button: true,
            label: widget.label,
            child: Material(
              color: c.surface,
              borderRadius: BorderRadius.circular(AppRadii.tile),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadii.tile),
                onHighlightChanged: (v) => setState(() => _pressed = v),
                onTap: () {
                  if (widget.isSos) {
                    HapticFeedback.mediumImpact();
                  } else {
                    HapticFeedback.lightImpact();
                  }
                  widget.onTap();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.tile),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        widget.tintColor.withValues(alpha: 0.28),
                        c.surface,
                      ],
                    ),
                    border: Border.all(
                      color: widget.isSos
                          ? widget.iconColor.withValues(alpha: 0.35)
                          : c.border,
                      width: 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: widget.tintColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          widget.icon,
                          size: 20,
                          color: widget.iconColor,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        widget.label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.tileLabel(c.textPrimary),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        width: 22,
                        height: 2.5,
                        decoration: BoxDecoration(
                          color: widget.iconColor.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(AppRadii.chip),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
