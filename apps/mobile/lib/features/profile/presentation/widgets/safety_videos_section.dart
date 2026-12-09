import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';

class SafetyVideoItem {
  final String id;
  final String title;
  final String category;
  final String youtubeUrl;
  final bool isCustom;

  const SafetyVideoItem({
    required this.id,
    required this.title,
    required this.category,
    required this.youtubeUrl,
    this.isCustom = false,
  });

  String? get youtubeVideoId {
    final uri = Uri.tryParse(youtubeUrl.trim());
    if (uri == null) return null;
    if (uri.host.contains('youtu.be') && uri.pathSegments.isNotEmpty) {
      return uri.pathSegments.first;
    }
    if (uri.queryParameters.containsKey('v')) {
      return uri.queryParameters['v'];
    }
    if (uri.pathSegments.contains('shorts') && uri.pathSegments.length >= 2) {
      return uri.pathSegments.last;
    }
    if (uri.pathSegments.contains('embed') && uri.pathSegments.length >= 2) {
      return uri.pathSegments.last;
    }
    return null;
  }

  String? get thumbnailUrl {
    final vid = youtubeVideoId;
    if (vid == null || vid.isEmpty) return null;
    return 'https://img.youtube.com/vi/$vid/hqdefault.jpg';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'youtubeUrl': youtubeUrl,
        'isCustom': isCustom,
      };

  factory SafetyVideoItem.fromJson(Map<String, dynamic> json) => SafetyVideoItem(
        id: json['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
        title: json['title'] as String? ?? 'Hazard Safety Guide',
        category: json['category'] as String? ?? 'General',
        youtubeUrl: json['youtubeUrl'] as String? ?? '',
        isCustom: json['isCustom'] as bool? ?? true,
      );
}

class SafetyVideosSection extends StatefulWidget {
  const SafetyVideosSection({super.key});

  @override
  State<SafetyVideosSection> createState() => _SafetyVideosSectionState();
}

class _SafetyVideosSectionState extends State<SafetyVideosSection> {
  static const String _prefsKey = 'safety_youtube_videos_v1';

  static const List<SafetyVideoItem> _defaultVideos = [
    SafetyVideoItem(
      id: 'def_flood',
      title: 'Flash Flood Survival: What To Do Before & During',
      category: 'Flood',
      youtubeUrl: 'https://www.youtube.com/watch?v=43M5mZuzHF8',
    ),
    SafetyVideoItem(
      id: 'def_quake',
      title: 'Earthquake Safety: Drop, Cover & Hold On Protocol',
      category: 'Earthquake',
      youtubeUrl: 'https://www.youtube.com/watch?v=BLEPakj1YTY',
    ),
    SafetyVideoItem(
      id: 'def_power',
      title: 'Downed Power Line & Electrical Hazard Safety',
      category: 'Electrical',
      youtubeUrl: 'https://www.youtube.com/watch?v=rM2V3w1S1sE',
    ),
    SafetyVideoItem(
      id: 'def_firstaid',
      title: 'Emergency First Aid & CPR Essentials in Disasters',
      category: 'First Aid',
      youtubeUrl: 'https://www.youtube.com/watch?v=cosVBV96E2g',
    ),
  ];

  List<SafetyVideoItem> _customVideos = [];

  @override
  void initState() {
    super.initState();
    _loadCustomVideos();
  }

  Future<void> _loadCustomVideos() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final list = (jsonDecode(raw) as List<dynamic>)
            .map((e) => SafetyVideoItem.fromJson(e as Map<String, dynamic>))
            .toList();
        if (mounted) {
          setState(() => _customVideos = list);
        }
      }
    } catch (_) {}
  }

  Future<void> _saveCustomVideos() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode(_customVideos.map((v) => v.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> _openVideo(SafetyVideoItem item) async {
    HapticFeedback.lightImpact();
    final uri = Uri.tryParse(item.youtubeUrl.trim());
    if (uri == null || !uri.hasScheme) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid YouTube URL')),
      );
      return;
    }

    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open ${item.youtubeUrl}')),
      );
    }
  }

  void _showAddVideoDialog() {
    final titleController = TextEditingController();
    final urlController = TextEditingController();
    String selectedCategory = 'Flood';
    final categories = ['Flood', 'Earthquake', 'Electrical', 'Landslide', 'First Aid', 'General'];

    showDialog(
      context: context,
      builder: (ctx) {
        final c = ctx.dsColors;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            backgroundColor: c.surface,
            title: Text('Add YouTube Safety Video', style: AppTypography.cardTitle(c.textPrimary)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Video Title',
                      hintText: 'e.g. Flood Evacuation Checklist',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: urlController,
                    decoration: const InputDecoration(
                      labelText: 'YouTube URL',
                      hintText: 'https://youtube.com/watch?v=...',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<String>(
                    initialValue: selectedCategory,
                    decoration: const InputDecoration(labelText: 'Hazard Category'),
                    items: categories
                        .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setDialogState(() => selectedCategory = val);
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
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: c.danger,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  final title = titleController.text.trim();
                  final url = urlController.text.trim();
                  if (title.isEmpty || url.isEmpty) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(content: Text('Please enter both a title and YouTube URL')),
                    );
                    return;
                  }
                  final normalizedUrl =
                      url.startsWith('http://') || url.startsWith('https://')
                          ? url
                          : 'https://$url';

                  final newItem = SafetyVideoItem(
                    id: 'vid_${DateTime.now().millisecondsSinceEpoch}',
                    title: title,
                    category: selectedCategory,
                    youtubeUrl: normalizedUrl,
                    isCustom: true,
                  );

                  setState(() => _customVideos = [newItem, ..._customVideos]);
                  await _saveCustomVideos();
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add Video'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _deleteCustomVideo(String id) async {
    setState(() => _customVideos.removeWhere((v) => v.id == id));
    await _saveCustomVideos();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;
    final allVideos = [..._customVideos, ..._defaultVideos];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'HAZARD SAFETY VIDEOS (YOUTUBE)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.sectionLabel(c.textSecondary),
              ),
            ),
            Semantics(
              button: true,
              label: 'Add YouTube Safety Video',
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
                child: TextButton.icon(
                  onPressed: _showAddVideoDialog,
                  icon: Icon(Icons.add_circle_outline_rounded, size: 18, color: c.danger),
                  label: Text(
                    'Add Video',
                    style: AppTypography.tileLabel(c.danger),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),

        SizedBox(
          height: 188,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: allVideos.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
            itemBuilder: (context, index) {
              final item = allVideos[index];
              final thumb = item.thumbnailUrl;

              return SizedBox(
                width: 230,
                child: Material(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    onTap: () => _openVideo(item),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadii.card),
                        border: Border.all(color: c.border, width: 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Thumbnail + Play Badge
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(AppRadii.card - 1),
                            ),
                            child: SizedBox(
                              height: 106,
                              width: double.infinity,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (thumb != null)
                                    Image.network(
                                      thumb,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => _ThumbFallback(c: c),
                                    )
                                  else
                                    _ThumbFallback(c: c),
                                  Container(
                                    color: Colors.black.withValues(alpha: 0.22),
                                    child: Center(
                                      child: Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: c.danger.withValues(alpha: 0.92),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.play_arrow_rounded,
                                          color: Colors.white,
                                          size: 24,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: AppSpacing.sm,
                                    left: AppSpacing.sm,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.sm,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: c.navy.withValues(alpha: 0.85),
                                        borderRadius: BorderRadius.circular(AppRadii.chip),
                                      ),
                                      child: Text(
                                        item.category,
                                        style: AppTypography.caption(Colors.white),
                                      ),
                                    ),
                                  ),
                                  if (item.isCustom)
                                    Positioned(
                                      top: AppSpacing.xs,
                                      right: AppSpacing.xs,
                                      child: InkWell(
                                        onTap: () => _deleteCustomVideo(item.id),
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(alpha: 0.65),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.close_rounded,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    item.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.tileLabel(c.textPrimary),
                                  ),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.smart_display_rounded,
                                        size: 14,
                                        color: c.danger,
                                      ),
                                      const SizedBox(width: AppSpacing.xs),
                                      Text(
                                        'Watch on YouTube',
                                        style: AppTypography.caption(c.textSecondary),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ThumbFallback extends StatelessWidget {
  final DisasterShieldColors c;

  const _ThumbFallback({required this.c});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: c.navy,
      child: const Center(
        child: Icon(Icons.smart_display_rounded, color: Colors.white54, size: 36),
      ),
    );
  }
}
