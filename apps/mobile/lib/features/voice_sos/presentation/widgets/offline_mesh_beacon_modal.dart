import 'package:flutter/material.dart';

class AppColors {
  static const primaryGreen = Color(0xFF059669);
  static const textSecondary = Color(0xFF94A3B8);
}

class OfflineMeshBeaconModal extends StatefulWidget {
  const OfflineMeshBeaconModal({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const OfflineMeshBeaconModal(),
    );
  }

  @override
  State<OfflineMeshBeaconModal> createState() => _OfflineMeshBeaconModalState();
}

class _OfflineMeshBeaconModalState extends State<OfflineMeshBeaconModal> {
  bool _isBroadcasting = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.76,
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
                    color: Colors.indigoAccent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.indigoAccent.withOpacity(0.3)),
                  ),
                  child: const Icon(Icons.wifi_tethering_rounded, color: Colors.indigoAccent, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Offline Mesh Beacon',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Zero-Cellular BLE Peer Relaying active',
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
                // Radio status card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _isBroadcasting ? Colors.indigoAccent.withOpacity(0.5) : Colors.white12,
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: _isBroadcasting ? Colors.greenAccent : Colors.grey,
                                  shape: BoxShape.circle,
                                  boxShadow: _isBroadcasting
                                      ? [BoxShadow(color: Colors.greenAccent.withOpacity(0.7), blurRadius: 8)]
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _isBroadcasting ? 'MESH BROADCAST ACTIVE' : 'BEACON MUTED',
                                style: TextStyle(
                                  color: _isBroadcasting ? Colors.greenAccent : Colors.grey,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                          Switch(
                            value: _isBroadcasting,
                            activeColor: Colors.indigoAccent,
                            onChanged: (val) => setState(() => _isBroadcasting = val),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildMetric('PEERS IN RANGE', '4 Phones', Icons.people_outline_rounded),
                          _buildMetric('HOP REACH', '3 Hops (450m)', Icons.alt_route_rounded),
                          _buildMetric('PACKET CRYPTO', 'AES-256', Icons.lock_outline_rounded),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),
                const Text(
                  'BROADCASTED SURVIVAL PAYLOAD',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(0.12)),
                  ),
                  child: Column(
                    children: [
                      _buildPayloadRow('Citizen ID', 'DS-C7726158'),
                      const Divider(color: Colors.white10, height: 16),
                      _buildPayloadRow('Emergency State', 'SHELTERING IN PLACE (HIGH LEVEL)'),
                      const Divider(color: Colors.white10, height: 16),
                      _buildPayloadRow('People Trapped', '3 Persons (1 Child)'),
                      const Divider(color: Colors.white10, height: 16),
                      _buildPayloadRow('Battery Remaining', '74%'),
                      const Divider(color: Colors.white10, height: 16),
                      _buildPayloadRow('GPS Last Lock', '6.9271° N, 79.8612° E (±4m)'),
                    ],
                  ),
                ),

                const SizedBox(height: 18),
                // Visual QR Aid Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.indigo.withOpacity(0.18), const Color(0xFF1E293B)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.indigoAccent.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.qr_code_2_rounded, color: Colors.black, size: 40),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Optical QR Triage Code',
                              style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Search crews can scan your phone screen without physical contact or network access.',
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetric(String label, String val, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.indigoAccent, size: 18),
        const SizedBox(height: 4),
        Text(val, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 9)),
      ],
    );
  }

  Widget _buildPayloadRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
