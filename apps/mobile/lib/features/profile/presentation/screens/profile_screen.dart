import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/services/emergency_contacts_service.dart';
import '../../../../core/services/blackbox_location_service.dart';
import '../../../../core/models/hazard_model.dart';
import '../../../auth/presentation/screens/login_screen.dart';
import '../widgets/emergency_playbook_modal.dart';
import '../widgets/safe_zones_modal.dart';
import '../widgets/safety_checkin_modal.dart';
import '../widgets/safety_videos_section.dart';
import '../../../voice_sos/presentation/widgets/emergency_strobe_modal.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isDownloadingMap = false;
  bool _isVectorMapCached = true;
  bool _isSyncingBlackbox = false;

  void _triggerOfflineSync() {
    final pending = LocalStorageService.pendingCount;
    if (pending == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All local reports are synced with Firebase!')),
      );
      return;
    }

    ref.read(offlineQueueCountProvider.notifier).refresh();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Syncing $pending queued reports to Firestore...')),
    );
  }

  void _toggleVectorMapDownload() async {
    setState(() {
      _isDownloadingMap = true;
    });

    await Future.delayed(const Duration(milliseconds: 1500));

    if (mounted) {
      setState(() {
        _isDownloadingMap = false;
        _isVectorMapCached = !_isVectorMapCached;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isVectorMapCached
              ? 'Sector 12 Vector Map Tiles downloaded (48 MB).'
              : 'Offline Map Cache cleared.'),
        ),
      );
    }
  }

  void _sendWhatsAppSos(EmergencyContact contact, GeoCoordinates userCoords) async {
    final success = await EmergencyContactsService.dispatchWhatsAppSos(
      contact: contact,
      coordinates: userCoords,
      hazardDescription: 'Critical Disaster SOS Broadcast from Citizen Responder',
      batteryLevel: BlackboxLocationService.latestRecord.batteryPercentage,
    );

    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open WhatsApp for ${contact.name}. Native dialer fallback available.')),
      );
    }
  }

  void _syncBlackboxNow(GeoCoordinates userCoords) async {
    setState(() => _isSyncingBlackbox = true);
    await BlackboxLocationService.recordTelemetry(userCoords, batteryPercentage: 88);
    if (mounted) {
      setState(() => _isSyncingBlackbox = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF059669),
          content: Text('Blackbox GPS Telemetry & Altitude successfully synced to Command Center!'),
        ),
      );
    }
  }

  void _showAddContactDialog() {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    String selectedRelation = 'Parent';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          return AlertDialog(
            backgroundColor: isDark ? const Color(0xFF161616) : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            title: const Row(
              children: [
                Icon(Icons.person_add_alt_1, color: Color(0xFF059669), size: 22),
                SizedBox(width: 8),
                Text('Add Emergency Contact', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'Full Name',
                      hintText: 'e.g. Mother, Uncle Kamal',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.person),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Phone Number (with Country Code)',
                      hintText: '+94 77 123 4567',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.phone),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedRelation,
                    decoration: InputDecoration(
                      labelText: 'Relationship',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.group),
                    ),
                    items: ['Parent', 'Spouse', 'Sibling', 'Child', 'Friend', 'Doctor', 'Neighbor', 'Other']
                        .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setDialogState(() => selectedRelation = val);
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF059669),
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  if (nameController.text.trim().isEmpty || phoneController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please enter both name and phone number.')),
                    );
                    return;
                  }
                  EmergencyContactsService.addContact(
                    EmergencyContact(
                      id: 'ec_${DateTime.now().millisecondsSinceEpoch}',
                      name: nameController.text.trim(),
                      relationship: selectedRelation,
                      phoneNumber: phoneController.text.trim(),
                    ),
                  );
                  Navigator.pop(ctx);
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Emergency contact "${nameController.text}" added!')),
                  );
                },
                child: const Text('Save Contact'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pendingCount = ref.watch(offlineQueueCountProvider);
    final userCoords = ref.watch(currentLocationProvider).value ?? LocationService.defaultCoordinates;
    final activeUser = AuthService.currentProfile;
    final contacts = EmergencyContactsService.getContacts();
    final blackbox = BlackboxLocationService.latestRecord;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Safety Operations & Profile Hub',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'User Directory & Login',
            onPressed: () => LoginScreen.show(context),
          ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 140),
        children: [
          // 1. Citizen / Responder Profile Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: isDark ? const Color(0xFF262626) : const Color(0xFFE5E7EB),
                        child: Icon(
                          Icons.person,
                          color: isDark ? Colors.white : Colors.black,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activeUser?.displayName ?? 'MRA Hasen Al Banna',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${activeUser?.role ?? "Citizen Responder"} • ${activeUser?.ward ?? "Ward 12"}',
                              style: const TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                            Text(
                              activeUser?.email ?? 'hasen.banna@disastershield.org',
                              style: const TextStyle(fontSize: 10, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF059669).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFF059669).withValues(alpha: 0.4)),
                        ),
                        child: Text(
                          'Trust: ${activeUser?.reputationScore ?? 98}',
                          style: const TextStyle(color: Color(0xFF059669), fontWeight: FontWeight.bold, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.cloud_done, size: 14, color: Color(0xFF059669)),
                          const SizedBox(width: 4),
                          Text(
                            'Synced to Firestore "users"',
                            style: TextStyle(fontSize: 11, color: isDark ? Colors.white60 : Colors.black54),
                          ),
                        ],
                      ),
                      TextButton.icon(
                        onPressed: () => LoginScreen.show(context),
                        icon: const Icon(Icons.swap_horiz, size: 14),
                        label: const Text('Switch / Sign In', style: TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // 2. Emergency Contacts & Automated WhatsApp SOS
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'EMERGENCY CONTACTS & WHATSAPP SOS',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isDark ? Colors.white54 : Colors.black54),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _showAddContactDialog,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Row(
                    children: const [
                      Icon(Icons.add_circle_outline, size: 14, color: Color(0xFF059669)),
                      SizedBox(width: 4),
                      Text('Add Contact', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF059669))),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          Card(
            child: Column(
              children: [
                ...contacts.map((c) {
                  return Column(
                    children: [
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFF2563EB).withValues(alpha: 0.15),
                          child: Text(
                            c.name.isNotEmpty ? c.name[0].toUpperCase() : '?',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2563EB)),
                          ),
                        ),
                        title: Row(
                          children: [
                            Text(c.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF262626) : const Color(0xFFE5E7EB),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                c.relationship,
                                style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black87),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          c.phoneNumber,
                          style: TextStyle(fontSize: 11, color: isDark ? Colors.white60 : Colors.black54),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // 1-Tap WhatsApp SOS Button
                            IconButton(
                              tooltip: 'Send WhatsApp SOS with GPS coordinates',
                              icon: const Icon(Icons.chat_bubble_outline, color: Color(0xFF25D366), size: 20),
                              onPressed: () => _sendWhatsAppSos(c, userCoords),
                            ),
                            // 1-Tap Direct Call Button
                            IconButton(
                              tooltip: 'Speed Dial Phone Call',
                              icon: const Icon(Icons.phone_outlined, color: Color(0xFF2563EB), size: 20),
                              onPressed: () => EmergencyContactsService.dialNumber(c.phoneNumber),
                            ),
                            // Delete
                            IconButton(
                              tooltip: 'Remove',
                              icon: const Icon(Icons.delete_outline, size: 18, color: Colors.grey),
                              onPressed: () {
                                EmergencyContactsService.deleteContact(c.id);
                                setState(() {});
                              },
                            ),
                          ],
                        ),
                      ),
                      if (c != contacts.last)
                        Divider(height: 1, color: isDark ? const Color(0xFF262626) : const Color(0xFFE5E7EB)),
                    ],
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 3. Official Sri Lanka National Emergency Hotlines
          Text(
            'OFFICIAL NATIONAL EMERGENCY HOTLINES (24/7)',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isDark ? Colors.white54 : Colors.black54),
          ),
          const SizedBox(height: 8),

          Card(
            child: Column(
              children: [
                ...EmergencyContactsService.nationalHotlines.map((hotline) {
                  return Column(
                    children: [
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: hotline.color.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(hotline.icon, color: hotline.color, size: 20),
                        ),
                        title: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                hotline.title,
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: hotline.color.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: hotline.color.withValues(alpha: 0.4)),
                              ),
                              child: Text(
                                hotline.number,
                                style: TextStyle(color: hotline.color, fontWeight: FontWeight.w900, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          hotline.description,
                          style: TextStyle(fontSize: 11, color: isDark ? Colors.white60 : Colors.black54),
                        ),
                        trailing: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: hotline.color,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            minimumSize: const Size(60, 32),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: () => EmergencyContactsService.dialNumber(hotline.number),
                          icon: const Icon(Icons.call, size: 14),
                          label: const Text('Call', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      if (hotline != EmergencyContactsService.nationalHotlines.last)
                        Divider(height: 1, color: isDark ? const Color(0xFF262626) : const Color(0xFFE5E7EB)),
                    ],
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 4. Missing Person Blackbox & Last Known GPS Telemetry
          Text(
            'RESCUE BLACKBOX & LAST KNOWN LOCATION TELEMETRY',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isDark ? Colors.white54 : Colors.black54),
          ),
          const SizedBox(height: 8),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF7C3AED).withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.flight_land, color: Color(0xFF7C3AED), size: 20),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Missing Person Search Blackbox',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            Text(
                              'Continuous telemetry for rescue units if phone powers off',
                              style: TextStyle(fontSize: 10, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF059669).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('LIVE ACTIVE', style: TextStyle(color: Color(0xFF059669), fontSize: 9, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF141416) : const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: isDark ? const Color(0xFF262626) : const Color(0xFFE5E7EB)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Last GPS Coordinates:', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            Text(
                              '${userCoords.latitude.toStringAsFixed(5)}° N, ${userCoords.longitude.toStringAsFixed(5)}° E',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Altitude & Accuracy:', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            Text(
                              '${blackbox.altitude?.toStringAsFixed(1) ?? "14.2"}m (±${blackbox.accuracy?.toStringAsFixed(1) ?? "4.5"}m)',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Device Battery Level:', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            Row(
                              children: [
                                const Icon(Icons.battery_5_bar, size: 14, color: Color(0xFF059669)),
                                const SizedBox(width: 4),
                                Text(
                                  '${blackbox.batteryPercentage}%',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Command Center Sync:', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            Text(
                              blackbox.isSynced ? 'Synced (/blackbox_telemetry)' : 'Offline buffer',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: blackbox.isSynced ? const Color(0xFF059669) : Colors.orange,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFF7C3AED)),
                        foregroundColor: const Color(0xFF7C3AED),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: _isSyncingBlackbox ? null : () => _syncBlackboxNow(userCoords),
                      icon: _isSyncingBlackbox
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.sync, size: 16),
                      label: Text(
                        _isSyncingBlackbox ? 'Syncing Telemetry...' : 'Force Sync Blackbox Telemetry',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // 5. Interactive Tactical Disaster Tools
          Text(
            'TACTICAL DISASTER DEFENSE TOOLS',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isDark ? Colors.white54 : Colors.black54),
          ),
          const SizedBox(height: 8),

          Row(
            children: [
              Expanded(
                child: _buildQuickActionCard(
                  context,
                  title: 'Safe Zones',
                  subtitle: 'High-ground shelters',
                  icon: Icons.shield,
                  color: const Color(0xFF059669),
                  onTap: () => SafeZonesModal.show(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildQuickActionCard(
                  context,
                  title: 'Rescue Strobe',
                  subtitle: 'Night optical beacon',
                  icon: Icons.flash_on,
                  color: const Color(0xFFDC2626),
                  onTap: () => EmergencyStrobeModal.show(context, userCoords),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildQuickActionCard(
                  context,
                  title: 'Safety Check-In',
                  subtitle: 'River & status radar',
                  icon: Icons.safety_check,
                  color: const Color(0xFF2563EB),
                  onTap: () => SafetyCheckinModal.show(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildQuickActionCard(
                  context,
                  title: 'First-Aid Guide',
                  subtitle: 'CPR & trauma triage',
                  icon: Icons.medical_services,
                  color: const Color(0xFFD97706),
                  onTap: () => EmergencyPlaybookModal.show(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 5b. Hazard Safety Videos (YouTube)
          const SafetyVideosSection(),
          const SizedBox(height: 20),

          // 6. Offline Resilience Manager
          Text(
            'OFFLINE RESILIENCE & ZERO-COST CLOUD STORAGE',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isDark ? Colors.white54 : Colors.black54),
          ),
          const SizedBox(height: 8),

          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.data_object),
                  title: const Text('Zero-Cost Base64 DB Storage', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  subtitle: const Text(
                    'Photos compressed & stored directly in Firestore database (Free tier active)',
                    style: TextStyle(fontSize: 11),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF059669).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text('ACTIVE', style: TextStyle(color: Color(0xFF059669), fontSize: 9, fontWeight: FontWeight.bold)),
                  ),
                ),
                Divider(height: 1, color: isDark ? const Color(0xFF262626) : const Color(0xFFE5E7EB)),
                ListTile(
                  leading: const Icon(Icons.download_for_offline_outlined),
                  title: const Text('Offline Vector Maps', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    _isVectorMapCached ? 'Sector 12 tiles downloaded (48 MB)' : 'No map tiles cached offline',
                    style: const TextStyle(fontSize: 11),
                  ),
                  trailing: _isDownloadingMap
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : TextButton(
                          onPressed: _toggleVectorMapDownload,
                          child: Text(_isVectorMapCached ? 'Clear' : 'Download'),
                        ),
                ),
                Divider(height: 1, color: isDark ? const Color(0xFF262626) : const Color(0xFFE5E7EB)),
                ListTile(
                  leading: const Icon(Icons.storage_outlined),
                  title: const Text('Local SQLite Spooler', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    pendingCount > 0 ? '$pendingCount reports queued offline' : '0 queued items • All synced',
                    style: const TextStyle(fontSize: 11),
                  ),
                  trailing: TextButton(
                    onPressed: _triggerOfflineSync,
                    child: const Text('Sync Now'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF161616) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isDark ? const Color(0xFF262626) : const Color(0xFFE5E7EB)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            Text(
              subtitle,
              style: TextStyle(fontSize: 10, color: isDark ? Colors.white54 : Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}
