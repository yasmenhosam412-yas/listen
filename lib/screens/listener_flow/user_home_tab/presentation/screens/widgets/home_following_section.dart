import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/screens/listener_flow/following/following_feed_loader.dart';
import 'package:liste/screens/listener_flow/following/following_store.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_section_header.dart';

class HomeFollowingSection extends StatefulWidget {
  const HomeFollowingSection({
    super.key,
    required this.onPlay,
    required this.onOpenFollowing,
    this.reloadToken = 0,
  });

  final void Function(EpisodeModel episode, List<EpisodeModel> queue) onPlay;
  final VoidCallback onOpenFollowing;
  final int reloadToken;

  @override
  State<HomeFollowingSection> createState() => _HomeFollowingSectionState();
}

class _HomeFollowingSectionState extends State<HomeFollowingSection> {
  static const double _cardWidth = 132;
  static const double _coverSize = 132;

  final _loader = FollowingFeedLoader();
  List<FollowingFeedItem> _items = const [];
  bool _loading = true;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    FollowingStore.instance.items.addListener(_onFollowChanged);
    unawaited(_reload());
  }

  @override
  void didUpdateWidget(covariant HomeFollowingSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloadToken != widget.reloadToken) {
      unawaited(_reload());
    }
  }

  @override
  void dispose() {
    FollowingStore.instance.items.removeListener(_onFollowChanged);
    super.dispose();
  }

  void _onFollowChanged() {
    unawaited(_reload());
  }

  Future<void> _reload() async {
    final requestId = ++_requestId;
    await FollowingStore.instance.ensureLoaded();
    if (!mounted || requestId != _requestId) return;

    final followedCount = FollowingStore.instance.items.value.length;
    if (followedCount == 0) {
      setState(() {
        _items = const [];
        _loading = false;
      });
      return;
    }

    setState(() => _loading = true);
    final feed = await _loader.load();
    if (!mounted || requestId != _requestId) return;
    setState(() {
      _items = feed;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final followedCount = FollowingStore.instance.items.value.length;

    if (!_loading && followedCount == 0 && _items.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 8, 10),
            child: HomeSectionHeader(
              title: AppTexts.followingFeedTitle,
              onSeeAll: followedCount > 0 ? widget.onOpenFollowing : null,
            ),
          ),
          if (_loading && _items.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: LinearProgressIndicator(minHeight: 2),
            )
          else if (_items.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(
                AppTexts.followingFeedEmpty,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: HomePageTheme.inkMuted,
                ),
              ),
            )
          else
            SizedBox(
              height: 188,
              child: ListView.separated(
                key: const PageStorageKey<String>('home_following_feed'),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: _items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final item = _items[index];
                  return _FollowingEpisodeCard(
                    item: item,
                    cardWidth: _cardWidth,
                    coverSize: _coverSize,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      final queue = [
                        for (final feedItem in _items) feedItem.episode,
                      ];
                      widget.onPlay(item.episode, queue);
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _FollowingEpisodeCard extends StatelessWidget {
  const _FollowingEpisodeCard({
    required this.item,
    required this.cardWidth,
    required this.coverSize,
    required this.onTap,
  });

  final FollowingFeedItem item;
  final double cardWidth;
  final double coverSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cover = item.episode.imageUrl.trim().isNotEmpty
        ? item.episode.imageUrl.trim()
        : item.channelImageUrl.trim();

    return SizedBox(
      width: cardWidth,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: coverSize,
                  height: coverSize,
                  child: cover.isEmpty
                      ? ColoredBox(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          child: Icon(
                            Icons.headphones_rounded,
                            color: AppColors.primary2,
                          ),
                        )
                      : CompactCachedImage(
                          imageUrl: cover,
                          width: coverSize,
                          height: coverSize,
                          preset: NetworkImagePreset.mini,
                          fit: BoxFit.cover,
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.episode.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.channelName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: HomePageTheme.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
