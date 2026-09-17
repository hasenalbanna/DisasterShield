import 'package:flutter/material.dart';
import '../models/hazard_model.dart';
import 'falcon_speech_bridge.dart';
import 'auth_service.dart';

class EmergencyContact {
  final String id;
  final String name;
  final String relationship;
  final String phoneNumber;
  final bool isPrimary;

  const EmergencyContact({
    required this.id,
    required this.name,
    required this.relationship,
    required this.phoneNumber,
    this.isPrimary = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'relationship': relationship,
    'phoneNumber': phoneNumber,
    'isPrimary': isPrimary,
  };

  factory EmergencyContact.fromJson(Map<String, dynamic> json) => EmergencyContact(
    id: json['id'] as String? ?? 'ec_${DateTime.now().millisecondsSinceEpoch}',
    name: json['name'] as String? ?? '',
    relationship: json['relationship'] as String? ?? 'Family',
    phoneNumber: json['phoneNumber'] as String? ?? '',
    isPrimary: json['isPrimary'] as bool? ?? false,
  );

  EmergencyContact copyWith({
    String? id,
    String? name,
    String? relationship,
    String? phoneNumber,
    bool? isPrimary,
  }) {
    return EmergencyContact(
      id: id ?? this.id,
      name: name ?? this.name,
      relationship: relationship ?? this.relationship,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      isPrimary: isPrimary ?? this.isPrimary,
    );
  }
}

class NationalHotline {
  final String title;
  final String agency;
  final String number;
  final String description;
  final IconData icon;
  final Color color;

  const NationalHotline({
    required this.title,
    required this.agency,
    required this.number,
    required this.description,
    required this.icon,
    required this.color,
  });
}

class EmergencyContactsService {
  static final List<EmergencyContact> _contacts = [
    const EmergencyContact(
      id: 'ec_default_1',
      name: 'Father (M. R. Al Banna)',
      relationship: 'Parent',
      phoneNumber: '+94771234567',
      isPrimary: true,
    ),
    const EmergencyContact(
      id: 'ec_default_2',
      name: 'Sarah Al Banna',
      relationship: 'Sister',
      phoneNumber: '+94719876543',
      isPrimary: false,
    ),
  ];

  static const List<NationalHotline> nationalHotlines = [
    NationalHotline(
      title: 'Disaster Operations (DMC)',
      agency: 'Disaster Management Center',
      number: '117',
      description: '24/7 National Emergency Command & Flood Rescue',
      icon: Icons.shield,
      color: Color(0xFFDC2626),
    ),
    NationalHotline(
      title: 'Ambulance (Suwa Seriya)',
      agency: '1990 Emergency Medical Service',
      number: '1990',
      description: 'Free 24/7 Rapid Medical Evacuation & Paramedics',
      icon: Icons.local_hospital,
      color: Color(0xFF059669),
    ),
    NationalHotline(
      title: 'Police Emergency',
      agency: 'Sri Lanka Police Department',
      number: '119',
      description: 'Immediate Police & Civil Protection Dispatch',
      icon: Icons.local_police,
      color: Color(0xFF2563EB),
    ),
    NationalHotline(
      title: 'Fire & Rescue Service',
      agency: 'Municipal Fire Brigade',
      number: '110',
      description: 'Fire Suppression & Structural Evacuation Units',
      icon: Icons.fire_truck,
      color: Color(0xFFEA580C),
    ),
    NationalHotline(
      title: 'Electricity Breakdown (CEB)',
      agency: 'Ceylon Electricity Board',
      number: '1987',
      description: 'Live Wire & Grid Hazard Disconnection Team',
      icon: Icons.bolt,
      color: Color(0xFFD97706),
    ),
  ];

  static List<EmergencyContact> getContacts() {
    return List.unmodifiable(_contacts);
  }

  static void addContact(EmergencyContact contact) {
    _contacts.add(contact);
  }

  static void updateContact(EmergencyContact updated) {
    final index = _contacts.indexWhere((c) => c.id == updated.id);
    if (index != -1) {
      _contacts[index] = updated;
    }
  }

  static void deleteContact(String id) {
    _contacts.removeWhere((c) => c.id == id);
  }

  /// 1-tap WhatsApp SOS dispatch to family or relative with live Google Maps link
  static Future<bool> dispatchWhatsAppSos({
    required EmergencyContact contact,
    required GeoCoordinates coordinates,
    String? hazardDescription,
    int? batteryLevel,
  }) async {
    final user = AuthService.currentProfile;
    final userName = user?.displayName ?? 'Disaster Responder';
    final mapsUrl = 'https://maps.google.com/?q=${coordinates.latitude},${coordinates.longitude}';
    final timeStr = DateTime.now().toLocal().toString().substring(11, 16);

    final buffer = StringBuffer();
    buffer.writeln('🚨 *EMERGENCY SOS - DISASTER SHIELD* 🚨');
    buffer.writeln('Immediate assistance required!');
    buffer.writeln('');
    buffer.writeln('👤 *Citizen:* $userName');
    buffer.writeln('📍 *Live GPS Location:*');
    buffer.writeln(mapsUrl);
    buffer.writeln('📐 *Coords:* ${coordinates.latitude.toStringAsFixed(5)}° N, ${coordinates.longitude.toStringAsFixed(5)}° E');
    if (hazardDescription != null && hazardDescription.isNotEmpty) {
      buffer.writeln('⚠️ *Situation:* $hazardDescription');
    }
    if (batteryLevel != null) {
      buffer.writeln('🔋 *Phone Battery:* $batteryLevel%');
    }
    buffer.writeln('🕒 *Time:* $timeStr');
    buffer.writeln('');
    buffer.writeln('Sent automatically via DisasterShield Falcon AI Emergency Network.');

    final message = buffer.toString();
    return await FalconSpeechBridge.launchWhatsApp(
      phone: contact.phoneNumber,
      text: message,
    );
  }

  /// 1-tap Dialing for phone number
  static Future<bool> dialNumber(String phoneNumber) async {
    return await FalconSpeechBridge.launchDialer(phoneNumber);
  }
}
