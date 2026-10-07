import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_section_header.dart';

class FeaturedCreatorsStrip extends StatefulWidget {
  const FeaturedCreatorsStrip({
    super.key,
    required this.onOpen,
  });

  final ValueChanged<String> onOpen;

  @override
  State<FeaturedCreatorsStrip> createState() => _FeaturedCreatorsStripState();
}

class _FeaturedCreatorsStripState extends State<FeaturedCreatorsStrip> {
  static const _ttl = Duration(minutes: 30);
  static const double _itemWidth = 72;
  static const double _itemHeight = 92;
  static const double _gap = 10;
  static const double _gridHeight = _itemHeight * 2 + _gap;
  static List<_Creator>? _cache;
  static DateTime? _cachedAt;

  List<_Creator> _talkers = const [];

  @override
  void initState() {
    super.initState();
    final cached = _cache;
    final at = _cachedAt;
    if (cached != null &&
        at != null &&
        DateTime.now().difference(at) < _ttl) {
      _talkers = cached;
      return;
    }
    _load();
  }

  Future<void> _load() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .where('isPremium', isEqualTo: true)
          .limit(12)
          .get();
      final talkers = <_Creator>[];
      for (final doc in snap.docs) {
        final data = doc.data();
        final type = (data['type'] ?? '').toString().toLowerCase();
        if (!type.contains('talk') &&
            !type.contains('writer') &&
            !type.contains('creator')) {
          continue;
        }
        talkers.add(
          _Creator(
            id: doc.id,
            name: (data['username'] ?? '').toString().trim(),
            image: (data['image'] ?? '').toString(),
          ),
        );
      }
      _cache = talkers;
      _cachedAt = DateTime.now();
      if (!mounted) return;
      setState(() => _talkers = talkers);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_talkers.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: HomeSectionHeader(title: AppTexts.premiumFeaturedCreators),
          ),
          SizedBox(
            height: _gridHeight,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: (_talkers.length / 2).ceil(),
              separatorBuilder: (_, __) => const SizedBox(width: _gap),
              itemBuilder: (context, index) {
                final top = _talkers[index * 2];
                final bottomIndex = index * 2 + 1;
                final bottom = bottomIndex < _talkers.length
                    ? _talkers[bottomIndex]
                    : null;
                return Column(
                  children: [
                    _creatorTile(top),
                    const SizedBox(height: _gap),
                    if (bottom != null)
                      _creatorTile(bottom)
                    else
                      const SizedBox(width: _itemWidth, height: _itemHeight),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _creatorTile(_Creator talker) {
    return InkWell(
      onTap: () => widget.onOpen(talker.id),
      child: SizedBox(
        width: _itemWidth,
        height: _itemHeight,
        child: Column(
          children: [
            ClipOval(
              child: SizedBox(
                width: 52,
                height: 52,
                child: talker.image.startsWith('http')
                    ? CompactCachedImage(
                        imageUrl: talker.image,
                        width: 52,
                        height: 52,
                        preset: NetworkImagePreset.mini,
                      )
                    : const ColoredBox(
                        color: Color(0x142A9D8F),
                        child: Icon(Icons.mic_rounded),
                      ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              talker.name.isEmpty ? AppTexts.premium : talker.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: HomePageTheme.inkPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Creator {
  const _Creator({
    required this.id,
    required this.name,
    required this.image,
  });

  final String id;
  final String name;
  final String image;
}
