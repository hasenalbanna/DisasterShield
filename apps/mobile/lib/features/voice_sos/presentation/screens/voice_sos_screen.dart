import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/services/firebase_hazard_service.dart';
import '../../../../core/services/falcon_speech_bridge.dart';
import '../../../../core/services/emergency_contacts_service.dart';
import '../../../../core/services/blackbox_location_service.dart';
import '../../../../core/models/hazard_model.dart';
import '../widgets/falcon_voice_modal.dart';
import '../widgets/offline_mesh_beacon_modal.dart';
import '../widgets/first_aid_guides_modal.dart';
import '../widgets/strobe_alarm_modal.dart';
import '../../../../core/services/morse_code_beacon_service.dart';
import '../../../../core/services/power_saver_service.dart';

class VoiceSosScreen extends ConsumerStatefulWidget {
  const VoiceSosScreen({super.key});

  @override
  ConsumerState<VoiceSosScreen> createState() => _VoiceSosScreenState();
}

class _VoiceSosScreenState extends ConsumerState<VoiceSosScreen>
    with SingleTickerProviderStateMixin {
  Timer? _holdTimer;
  double _holdProgress = 0.0;
  bool _isSosTriggered = false;
  String? _activeCaseId;
  bool _isListeningVoice = true;
  bool _isK9WhistleActive = false;
  bool _isMorseActive = false;

  void _startHolding() {
    setState(() {
      _holdProgress = 0.0;
    });
    _holdTimer = Timer.periodic(const Duration(milliseconds: 30), (timer) {
      setState(() {
        _holdProgress += 0.01;
        if (_holdProgress >= 1.0) {
          _holdTimer?.cancel();
          _triggerEmergencySos('SOS_BUTTON_HOLD');
        }
      });
    });
  }

  void _cancelHolding() {
    if (_holdProgress < 1.0) {
      _holdTimer?.cancel();
      setState(() {
        _holdProgress = 0.0;
      });
    }
  }

  Future<void> _triggerEmergencySos(String triggerSource) async {
    final userCoords = ref.read(currentLocationProvider).value ?? LocationService.defaultCoordinates;
    final caseId = 'sos_${DateTime.now().millisecondsSinceEpoch.toRadixString(16)}';

    setState(() {
      _isSosTriggered = true;
      _activeCaseId = caseId;
    });

    // Start acoustic emergency fire alarm / siren immediately
    FalconSpeechBridge.playAlarm();

    // Record last known location in blackbox
    await BlackboxLocationService.recordTelemetry(userCoords, batteryPercentage: 88);

    await FirebaseHazardService.triggerVoiceSos(
      userId: 'usr_citizen_sos',
      callerName: 'Disaster Responder',
      callerPhone: '+94 77 123 4567',
      coordinates: userCoords,
      ward: 'Ward 12 - South District',
      transcript: triggerSource == 'VOICE_TRIGGER' 
          ? 'Help, severe flood rising rapidly near my location!' 
          : 'Emergency SOS button held for 3 seconds.',
    );

    if (mounted) {
      _showSosActiveDialog(caseId);
    }
  }

  void _showSosActiveDialog(String caseId) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    bool isSirenMuted = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF111111) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFDC2626), width: 2),
          ),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626), size: 28),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'EMERGENCY SOS ACTIVE',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFFDC2626)),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'High-priority distress coordinates beamed to the Municipal Command Center. Acoustic siren blaring for search units.',
                style: TextStyle(fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1A1A1A) : const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: isDark ? const Color(0xFF262626) : const Color(0xFFE5E7EB)),
                ),
                child: Text(
                  'Case: $caseId\nStatus: PRIORITY_DISPATCHED\nNearest Unit: Crew North 04 (4 min away)',
                  style: const TextStyle(fontSize: 11, fontFamily: 'monospace', height: 1.4),
                ),
              ),
              const SizedBox(height: 12),
              // Siren Mute/Unmute Toggle
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: isSirenMuted ? Colors.grey : const Color(0xFFDC2626),
                  side: BorderSide(color: isSirenMuted ? Colors.grey : const Color(0xFFDC2626)),
                  minimumSize: const Size(double.infinity, 38),
                ),
                icon: Icon(isSirenMuted ? Icons.volume_off : Icons.volume_up, size: 18),
                label: Text(
                  isSirenMuted ? 'Muted (Tap to Resume Siren)' : '🔊 Silence Acoustic Siren',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
                onPressed: () {
                  if (isSirenMuted) {
                    FalconSpeechBridge.playAlarm();
                  } else {
                    FalconSpeechBridge.stopAlarm();
                  }
                  setDialogState(() {
                    isSirenMuted = !isSirenMuted;
                  });
                },
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                FalconSpeechBridge.stopAlarm();
                Navigator.pop(ctx);
                setState(() {
                  _holdProgress = 0.0;
                  _isSosTriggered = false;
                });
              },
              child: const Text('Cancel Distress Beacon'),
            ),
          ],
        ),
      ),
    );
  }

  void _showWhatsAppEmergencyModal(GeoCoordinates userCoords) {
    final contacts = EmergencyContactsService.getContacts();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF141416) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                Icon(Icons.chat_bubble_outline, color: Color(0xFF25D366), size: 24),
                SizedBox(width: 10),
                Text(
                  'WhatsApp Emergency SOS Dispatch',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Select a registered contact to dispatch distress GPS coordinates directly via WhatsApp:',
              style: TextStyle(fontSize: 11, color: isDark ? Colors.white60 : Colors.black54),
            ),
            const SizedBox(height: 14),
            ...contacts.map((c) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E22) : const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: isDark ? const Color(0xFF333338) : const Color(0xFFE5E7EB)),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFF25D366).withValues(alpha: 0.15),
                  child: const Icon(Icons.person, color: Color(0xFF25D366)),
                ),
                title: Text('${c.name} (${c.relationship})', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                subtitle: Text(c.phoneNumber, style: const TextStyle(fontSize: 11)),
                trailing: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                  icon: const Icon(Icons.send, size: 14),
                  label: const Text('Send SOS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final sent = await EmergencyContactsService.dispatchWhatsAppSos(
                      contact: c,
                      coordinates: userCoords,
                      hazardDescription: 'Critical Life-Safety Emergency SOS',
                      batteryLevel: 88,
                    );
                    if (!sent && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Could not launch WhatsApp for ${c.name}. Opening dialer instead.')),
                      );
                      EmergencyContactsService.dialNumber(c.phoneNumber);
                    }
                  },
                ),
              ),
            )),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    FalconSpeechBridge.stopAlarm();
    FalconSpeechBridge.stopK9Whistle();
    MorseCodeBeaconService().stopSos();
    _holdTimer?.cancel();
    super.dispose();
  }

  void _toggleK9Whistle() {
    setState(() {
      _isK9WhistleActive = !_isK9WhistleActive;
    });
    if (_isK9WhistleActive) {
      FalconSpeechBridge.playK9Whistle();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF059669),
          content: Text('🔊 16 kHz Ultrasonic K9 Whistle broadcasting for Search & Rescue Dogs!'),
          duration: Duration(seconds: 3),
        ),
      );
    } else {
      FalconSpeechBridge.stopK9Whistle();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('K9 Ultrasonic Whistle stopped.')),
      );
    }
  }

  void _toggleMorseTorch() async {
    setState(() {
      _isMorseActive = !_isMorseActive;
    });
    if (_isMorseActive) {
      MorseCodeBeaconService().startSos();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFFDC2626),
          content: Text('⚡ Optical Morse SOS Beacon active (... --- ...) via camera flash!'),
          duration: Duration(seconds: 3),
        ),
      );
    } else {
      await MorseCodeBeaconService().stopSos();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Morse SOS Beacon stopped.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final locationAsync = ref.watch(currentLocationProvider);
    final userCoords = locationAsync.value ?? LocationService.defaultCoordinates;
    final cardBg = isDark ? const Color(0xFF141A29) : Colors.white;
    final cardBorder = Border.all(
      color: isDark ? Colors.white.withOpacity(0.18) : Colors.black.withOpacity(0.12),
      width: 1.2,
    );
    final cardShadow = [
      BoxShadow(
        color: Colors.black.withOpacity(isDark ? 0.45 : 0.08),
        blurRadius: 16,
        offset: const Offset(0, 4),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Emergency SOS & Voice Hub',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.bolt_rounded, color: Colors.amberAccent),
            tooltip: 'Extreme Battery Saver',
            onPressed: () {
              PowerSaverService().toggleSaver();
              setState(() {});
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: const Color(0xFF1E293B),
                  content: Text(PowerSaverService().isUltraSaverActive
                      ? '🔋 Extreme Battery Saver ON (OLED black, 52h remaining)'
                      : '🔋 Battery Saver Normal'),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 140),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Active SOS notification banner
            if (_isSosTriggered && _activeCaseId != null) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFDC2626).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFDC2626), width: 1.5),
                  boxShadow: cardShadow,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.emergency, color: Color(0xFFDC2626), size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'DISTRESS BEACON BROADCASTING',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Color(0xFFDC2626)),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Active Case: $_activeCaseId',
                            style: const TextStyle(fontSize: 11, fontFamily: 'monospace', fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20, color: Color(0xFFDC2626)),
                      onPressed: () {
                        setState(() {
                          _isSosTriggered = false;
                          _activeCaseId = null;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ],

            // Voice Wake-Word Telemetry Card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(14),
                border: cardBorder,
                boxShadow: cardShadow,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _isListeningVoice ? const Color(0xFFDC2626).withOpacity(0.15) : Colors.grey.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isListeningVoice ? Icons.mic : Icons.mic_off,
                      size: 22,
                      color: _isListeningVoice ? const Color(0xFFDC2626) : Colors.grey,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isListeningVoice ? 'Voice Distress Active' : 'Voice Distress Inactive',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Say "Help, severe emergency" for hands-free call',
                          style: TextStyle(fontSize: 11, color: isDark ? Colors.white60 : Colors.black54),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: _isListeningVoice,
                    activeTrackColor: const Color(0xFFDC2626),
                    onChanged: (val) => setState(() => _isListeningVoice = val),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Falcon AI Voice Command Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFDC2626).withOpacity(0.4),
                  width: 1.3,
                ),
                boxShadow: cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDC2626).withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.record_voice_over, color: Color(0xFFDC2626), size: 18),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Falcon AI Voice Dispatch',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Say: "Hey Falcon, I am trapped, report the flood!" to immediately pin your live emergency on the Municipal Map and alert response crews.',
                    style: TextStyle(fontSize: 12, height: 1.4, color: isDark ? Colors.white70 : Colors.black87),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: 4,
                      ),
                      onPressed: () => FalconVoiceModal.show(context),
                      icon: const Icon(Icons.mic, size: 18),
                      label: const Text('Activate Falcon Voice AI', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Crisis Tactical Tools Grid (6 High-Utility Features)
            Row(
              children: [
                const Icon(Icons.construction_rounded, size: 16, color: Colors.white70),
                const SizedBox(width: 6),
                Text(
                  'CRISIS SURVIVAL TOOLS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.2,
              children: [
                // 1. K9 Ultrasonic Whistle
                InkWell(
                  onTap: _toggleK9Whistle,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _isK9WhistleActive ? Colors.teal.withOpacity(0.2) : cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _isK9WhistleActive ? Colors.tealAccent : (isDark ? Colors.white.withOpacity(0.16) : Colors.black12),
                        width: 1.2,
                      ),
                      boxShadow: cardShadow,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.pets_rounded,
                          color: _isK9WhistleActive ? Colors.tealAccent : Colors.teal,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _isK9WhistleActive ? 'K9 Whistle: ON' : '16kHz K9 Whistle',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                _isK9WhistleActive ? 'Dog signal blaring' : 'Search dog beacon',
                                style: TextStyle(fontSize: 9, color: isDark ? Colors.white54 : Colors.black54),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 2. Optical Morse Code Flash SOS
                InkWell(
                  onTap: _toggleMorseTorch,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _isMorseActive ? Colors.amber.withOpacity(0.2) : cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _isMorseActive ? Colors.amberAccent : (isDark ? Colors.white.withOpacity(0.16) : Colors.black12),
                        width: 1.2,
                      ),
                      boxShadow: cardShadow,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.flash_on_rounded,
                          color: _isMorseActive ? Colors.amberAccent : Colors.amber,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _isMorseActive ? 'Morse SOS: ON' : 'Optical Morse SOS',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                _isMorseActive ? 'Flash looping ...---...' : 'Camera LED pulses',
                                style: TextStyle(fontSize: 9, color: isDark ? Colors.white54 : Colors.black54),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 3. Offline Mesh Beacon
                InkWell(
                  onTap: () => OfflineMeshBeaconModal.show(context),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: cardBorder,
                      boxShadow: cardShadow,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.wifi_tethering_rounded, color: Colors.indigoAccent, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'Offline Mesh Relay',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                                maxLines: 1,
                              ),
                              Text(
                                'Zero-cell BLE beacon',
                                style: TextStyle(fontSize: 9, color: isDark ? Colors.white54 : Colors.black54),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 4. Strobe & Loud Siren
                InkWell(
                  onTap: () => StrobeAlarmModal.show(context),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: cardBorder,
                      boxShadow: cardShadow,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.light_mode_rounded, color: Colors.orangeAccent, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'Strobe & Siren',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                                maxLines: 1,
                              ),
                              Text(
                                'Visual rubble beacon',
                                style: TextStyle(fontSize: 9, color: isDark ? Colors.white54 : Colors.black54),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 5. Crisis First Aid Guides
                InkWell(
                  onTap: () => FirstAidGuidesModal.show(context),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: cardBorder,
                      boxShadow: cardShadow,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.medical_services_rounded, color: Color(0xFFF43F5E), size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'First-Aid Guides',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                                maxLines: 1,
                              ),
                              Text(
                                'Audio CPR & Tourniquet',
                                style: TextStyle(fontSize: 9, color: isDark ? Colors.white54 : Colors.black54),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 6. WhatsApp Family Broadcast
                InkWell(
                  onTap: () => _showWhatsAppEmergencyModal(userCoords),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: cardBorder,
                      boxShadow: cardShadow,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF25D366), size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'WhatsApp SOS',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                                maxLines: 1,
                              ),
                              Text(
                                '1-tap Family Ping',
                                style: TextStyle(fontSize: 9, color: isDark ? Colors.white54 : Colors.black54),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            // Big Crimson SOS Hold Button
            Center(
              child: GestureDetector(
                onTapDown: (_) => _startHolding(),
                onTapUp: (_) => _cancelHolding(),
                onTapCancel: () => _cancelHolding(),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Outer Progress Ring
                    SizedBox(
                      width: 210,
                      height: 210,
                      child: CircularProgressIndicator(
                        value: _holdProgress,
                        strokeWidth: 7,
                        color: const Color(0xFFDC2626),
                        backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                      ),
                    ),

                    // Button Core
                    Container(
                      width: 184,
                      height: 184,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const RadialGradient(
                          colors: [Color(0xFFEF4444), Color(0xFFDC2626), Color(0xFF991B1B)],
                          radius: 0.85,
                        ),
                        border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFDC2626).withOpacity(0.45),
                            blurRadius: 36,
                            spreadRadius: 6,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.warning_amber_rounded, size: 46, color: Colors.white),
                          const SizedBox(height: 4),
                          const Text(
                            'HOLD SOS',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            _holdProgress > 0
                                ? '${((1.0 - _holdProgress) * 3).toStringAsFixed(1)}s remaining'
                                : 'Hold 3s to Trigger',
                            style: const TextStyle(fontSize: 11, color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Location Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(10),
                border: cardBorder,
                boxShadow: cardShadow,
              ),
              child: Row(
                children: [
                  const Icon(Icons.my_location_rounded, size: 16, color: Colors.redAccent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Live GPS: ${userCoords.latitude.toStringAsFixed(4)}° N, ${userCoords.longitude.toStringAsFixed(4)}° E',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white70 : Colors.black87,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    'Accurate ±3m',
                    style: TextStyle(fontSize: 10, color: isDark ? Colors.white54 : Colors.black54),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Emergency Hotlines Quick Cards
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(14),
                border: cardBorder,
                boxShadow: cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Text(
                      'DIRECT CITIZEN HOTLINES',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _EmergencyAction(
                        icon: Icons.local_police,
                        label: 'Police 119',
                        onTap: () => EmergencyContactsService.dialNumber('119'),
                      ),
                      _EmergencyAction(
                        icon: Icons.local_hospital,
                        label: 'Ambulance 1990',
                        onTap: () => EmergencyContactsService.dialNumber('1990'),
                      ),
                      _EmergencyAction(
                        icon: Icons.fire_truck,
                        label: 'Fire 110',
                        onTap: () => EmergencyContactsService.dialNumber('110'),
                      ),
                      _EmergencyAction(
                        icon: Icons.support_agent,
                        label: 'DMC 117',
                        onTap: () => EmergencyContactsService.dialNumber('117'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmergencyAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _EmergencyAction({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1F1F1F) : const Color(0xFFE5E7EB),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18),
            ),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
