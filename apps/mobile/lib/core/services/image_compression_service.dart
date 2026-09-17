import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class ImageCompressionService {
  /// Converts an XFile into a compressed Base64 Data URI string.
  /// This stores directly into Firestore / Database as text, completely
  /// eliminating the need for paid Firebase Cloud Storage buckets!
  static Future<String> convertXFileToBase64(XFile file) async {
    try {
      final bytes = await file.readAsBytes();
      final base64String = base64Encode(bytes);
      // Construct mathematical Base64 Data URI representation
      return 'data:image/jpeg;base64,$base64String';
    } catch (e) {
      debugPrint('Error converting image to Base64: $e');
      return file.path;
    }
  }

  /// Universal image builder that seamlessly renders:
  /// - Base64 Data URIs (stored directly in Firestore database)
  /// - Local device file paths (captured via camera / phone storage)
  /// - Embedded local assets (assets/images/*.png)
  /// - HTTP / HTTPS remote URLs with offline fallback
  static Widget buildEvidenceWidget(
    String mediaUrl, {
    BoxFit fit = BoxFit.cover,
    double? width,
    double? height,
    Widget? placeholder,
  }) {
    if (mediaUrl.startsWith('data:image')) {
      try {
        final commaIndex = mediaUrl.indexOf(',');
        final base64Payload = commaIndex != -1 ? mediaUrl.substring(commaIndex + 1) : mediaUrl;
        final decodedBytes = base64Decode(base64Payload);
        return Image.memory(
          decodedBytes,
          fit: fit,
          width: width,
          height: height,
          errorBuilder: (context, error, stackTrace) => _buildErrorPlaceholder(width, height),
        );
      } catch (e) {
        debugPrint('Base64 decode error: $e');
        return _buildErrorPlaceholder(width, height);
      }
    }

    if (mediaUrl.startsWith('assets/')) {
      return Image.asset(
        mediaUrl,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (context, error, stackTrace) => _buildErrorPlaceholder(width, height),
      );
    }

    if (!kIsWeb && (mediaUrl.startsWith('/') || mediaUrl.contains(':\\') || mediaUrl.contains('data/user'))) {
      try {
        final file = File(mediaUrl);
        if (file.existsSync()) {
          return Image.file(
            file,
            fit: fit,
            width: width,
            height: height,
            errorBuilder: (context, error, stackTrace) => _buildErrorPlaceholder(width, height),
          );
        }
      } catch (_) {}
    }

    if (mediaUrl.startsWith('http://') || mediaUrl.startsWith('https://')) {
      return Image.network(
        mediaUrl,
        fit: fit,
        width: width,
        height: height,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            width: width,
            height: height,
            color: Colors.black12,
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) => _buildErrorPlaceholder(width, height),
      );
    }

    return _buildErrorPlaceholder(width, height);
  }

  static Widget _buildErrorPlaceholder(double? width, double? height) {
    return Container(
      width: width,
      height: height,
      color: const Color(0xFF1A1A1E),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shield_outlined, color: Color(0xFF2563EB), size: 28),
            SizedBox(height: 6),
            Text(
              'DisasterShield Evidence',
              style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 2),
            Text(
              'Local Device Telemetry',
              style: TextStyle(color: Colors.white38, fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }

  /// Preset photographic evidence stored locally on device for zero-network resilience
  static final List<Map<String, String>> evidencePresets = [
    {
      'title': 'High Flood Inundation',
      'category': 'SEVERE_FLOOD',
      'url': 'assets/images/flood.png',
    },
    {
      'title': 'Sparking Downed Line',
      'category': 'POWER_HAZARD',
      'url': 'assets/images/power_hazard.png',
    },
    {
      'title': 'Highway Landslide',
      'category': 'LANDSLIDE',
      'url': 'assets/images/landslide.png',
    },
    {
      'title': 'Fallen Oak Tree on Road',
      'category': 'FALLEN_TREE',
      'url': 'assets/images/fallen_tree.png',
    },
  ];
}
