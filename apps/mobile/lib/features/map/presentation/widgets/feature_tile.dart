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
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.tile),
                    border: Border.all(color: c.border, width: 1),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: widget.tintColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          widget.icon,
                          size: 22,
                          color: widget.iconColor,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        widget.label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.tileLabel(c.textPrimary),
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
