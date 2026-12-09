import 'package:flutter/material.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';

class HomeCoachMark {
  HomeCoachMark._();

  static void show({
    required BuildContext context,
    required GlobalKey commandCenterKey,
    required GlobalKey sosButtonKey,
    required VoidCallback onComplete,
  }) {
    final c = context.dsColors;
    final targets = <TargetFocus>[];

    if (sosButtonKey.currentContext != null) {
      targets.add(
        TargetFocus(
          identify: 'sos_button',
          keyTarget: sosButtonKey,
          shape: ShapeLightFocus.RRect,
          radius: AppRadii.nav,
          contents: [
            TargetContent(
              align: ContentAlign.top,
              builder: (ctx, controller) => _CoachCard(
                title: 'Emergency SOS',
                body: 'Tap here anytime to hold for 3 seconds and trigger rescue dispatch, siren, and strobe.',
                buttonLabel: 'Next',
                accent: c.sosColor,
                onTap: controller.next,
              ),
            ),
          ],
        ),
      );
    }

    if (commandCenterKey.currentContext != null) {
      targets.add(
        TargetFocus(
          identify: 'command_center',
          keyTarget: commandCenterKey,
          shape: ShapeLightFocus.RRect,
          radius: AppRadii.tile,
          contents: [
            TargetContent(
              align: ContentAlign.bottom,
              builder: (ctx, controller) => _CoachCard(
                title: 'Disaster Command Center',
                body: 'Launch Radar, Photo Reporting, SOS, Tracker, Safety Guides, Weather, Routes, or Falcon Voice AI in one tap.',
                buttonLabel: 'Got it',
                accent: c.info,
                onTap: controller.next,
              ),
            ),
          ],
        ),
      );
    }

    if (targets.isEmpty) {
      onComplete();
      return;
    }

    TutorialCoachMark(
      targets: targets,
      colorShadow: c.navy,
      opacityShadow: 0.82,
      textSkip: 'SKIP',
      paddingFocus: AppSpacing.sm,
      onFinish: onComplete,
      onSkip: () {
        onComplete();
        return true;
      },
    ).show(context: context);
  }
}

class _CoachCard extends StatelessWidget {
  final String title;
  final String body;
  final String buttonLabel;
  final Color accent;
  final VoidCallback onTap;

  const _CoachCard({
    required this.title,
    required this.body,
    required this.buttonLabel,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadii.tile),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.cardTitle(const Color(0xFF0F172A))),
          const SizedBox(height: AppSpacing.xs),
          Text(body, style: AppTypography.bodySmall(const Color(0xFF475569))),
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                minimumSize: const Size(88, 40),
              ),
              onPressed: onTap,
              child: Text(buttonLabel),
            ),
          ),
        ],
      ),
    );
  }
}
