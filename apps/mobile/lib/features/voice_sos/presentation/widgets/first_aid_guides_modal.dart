import 'package:flutter/material.dart';
import '../../../../core/services/falcon_speech_bridge.dart';

class AppColors {
  static const primaryGreen = Color(0xFF059669);
  static const textSecondary = Color(0xFF94A3B8);
}

class FirstAidGuidesModal extends StatelessWidget {
  const FirstAidGuidesModal({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const FirstAidGuidesModal(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: Colors.white.withOpacity(0.18), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.6),
            blurRadius: 30,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.3),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF43F5E).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF43F5E).withOpacity(0.3)),
                  ),
                  child: const Icon(Icons.medical_services_rounded, color: Color(0xFFF43F5E), size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Crisis First-Aid Guides',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Offline audio & visual emergency step-by-step',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white12, height: 1),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
              children: [
                _buildGuideCard(
                  title: 'Arterial Bleeding / Tourniquet',
                  urgency: 'CRITICAL PRIORITY',
                  urgencyColor: const Color(0xFFEF4444),
                  steps: [
                    'Apply direct hard pressure on the wound with clean cloth.',
                    'If limb bleeding does not stop, wrap tourniquet 5cm above wound.',
                    'Twist rod/pen until pulse stops and bleeding halts. Note the time.',
                  ],
                  voiceText: 'For severe bleeding, apply hard pressure immediately. If bleeding continues, apply a tourniquet 5 centimeters above the wound and tighten until bleeding ceases.',
                ),
                _buildGuideCard(
                  title: 'Adult CPR (Chest Compressions)',
                  urgency: 'NO BREATHING / UNRESPONSIVE',
                  urgencyColor: const Color(0xFFEF4444),
                  steps: [
                    'Place heel of hand on center of chest. Interlock fingers.',
                    'Push hard and fast: 100 to 120 beats per minute, 5 cm deep.',
                    'Allow complete chest recoil between each compression.',
                  ],
                  voiceText: 'Place hands in center of chest. Push hard and fast at 100 to 120 beats per minute, depressing the chest 5 centimeters.',
                ),
                _buildGuideCard(
                  title: 'Flood Hypothermia & Submersion',
                  urgency: 'URGENT RESCUE',
                  urgencyColor: Colors.amberAccent,
                  steps: [
                    'Remove soaked clothing immediately in shelter.',
                    'Wrap in dry thermal blanket or multiple layers.',
                    'Do not rub cold limbs. Warm core trunk first.',
                  ],
                  voiceText: 'Remove wet clothes immediately. Wrap victim in dry blankets and warm their chest first. Never aggressively rub cold skin.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _buildGuideCard({
    required String title,
    required String urgency,
    required Color urgencyColor,
    required List<String> steps,
    required String voiceText,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.14), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: urgencyColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: urgencyColor.withOpacity(0.4)),
                ),
                child: Text(
                  urgency,
                  style: TextStyle(
                    color: urgencyColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.volume_up_rounded, color: AppColors.primaryGreen, size: 20),
                tooltip: 'Read Audio Guide',
                onPressed: () => FalconSpeechBridge.speak(voiceText),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ...steps.asMap().entries.map((entry) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${entry.key + 1}. ', style: const TextStyle(color: AppColors.primaryGreen, fontWeight: FontWeight.bold, fontSize: 13)),
                  Expanded(
                    child: Text(entry.value, style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.3)),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
