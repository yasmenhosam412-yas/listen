import 'package:liste/core/global/rss_cache_manager.dart';
import 'package:liste/core/helpers/rss_parser.dart';
import 'package:liste/screens/listener_flow/following/following_store.dart';
import 'package:liste/screens/listener_flow/published_tab/data/data_sources/channel_episode_hydrator.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/wishlist/show_wishlist_store.dart';

class FollowingFeedItem {
  const FollowingFeedItem({
    required this.episode,
    required this.publisherId,
    required this.channelName,
    required this.channelImageUrl,
  });

  final EpisodeModel episode;
  final String publisherId;
  final String channelName;
  final String channelImageUrl;
}

/// Loads recent episodes from followed channels (published + RSS feeds).
class FollowingFeedLoader {
  FollowingFeedLoader({
    ChannelEpisodeHydrator? hydrator,
    RssCacheManager? rssCache,
  })  : _hydrator = hydrator ?? ChannelEpisodeHydrator(),
        _rssCache = rssCache ?? RssCacheManager();

  final ChannelEpisodeHydrator _hydrator;
  final RssCacheManager _rssCache;

  static const int maxChannels = 12;
  static const int perChannel = 3;
  static const int maxFeedItems = 24;
  static const int rssFetchLimit = 8;

  Future<List<FollowingFeedItem>> load({
    int maxChannels = FollowingFeedLoader.maxChannels,
    int perChannel = FollowingFeedLoader.perChannel,
    int maxItems = FollowingFeedLoader.maxFeedItems,
  }) async {
    await FollowingStore.instance.ensureLoaded();
    final followed =
        FollowingStore.instance.items.value.take(maxChannels).toList();
    if (followed.isEmpty) return const [];

    final channelFeeds = await Future.wait(
      followed.map(
        (channel) => _loadChannel(
          channel,
          perChannel: perChannel,
        ),
      ),
    );

    final collected = <FollowingFeedItem>[
      for (final items in channelFeeds) ...items,
    ];

    collected.sort((a, b) => _byNewest(a.episode, b.episode));
    if (collected.length <= maxItems) return collected;
    return collected.sublist(0, maxItems);
  }

  Future<List<FollowingFeedItem>> _loadChannel(
    ShowWishlistItem channel, {
    required int perChannel,
  }) async {
    final publisherId = channel.publisherId.trim();
    final byKey = <String, EpisodeModel>{};

    List<EpisodeModel>? published;
    if (publisherId.isNotEmpty) {
      published = await _hydrator.fetchPublishedEpisodes(
        publisherId: publisherId,
      );
    }

    var feedUrl = channel.rssFeedUrl.trim();
    if (published != null) {
      for (final episode in published) {
        final media = episode.mediaUrl.trim();
        if (feedUrl.isEmpty &&
            media.isNotEmpty &&
            (episode.isRssPlaceholder ||
                EpisodeModel.looksLikeRssFeedUrl(media))) {
          feedUrl = media;
        }
        if (episode.isListableEpisode) {
          byKey[_dedupeKey(episode)] = episode;
        }
      }
    }

    if (feedUrl.isNotEmpty) {
      if (channel.rssFeedUrl.trim().isEmpty) {
        await FollowingStore.instance.rememberRssFeedUrl(
          channel.id,
          feedUrl,
        );
      }
      final rssEpisodes = await _loadRssEpisodes(
        feedUrl,
        userId: publisherId.isNotEmpty ? publisherId : channel.id,
      );
      for (final episode in rssEpisodes) {
        if (!episode.isListableEpisode) continue;
        // Prefer fresh RSS rows so newly published items replace stale cache.
        byKey[_dedupeKey(episode)] = episode;
      }
    }

    if (byKey.isEmpty) return const [];

    final newest = byKey.values.toList()..sort(_byNewest);
    return [
      for (final episode in newest.take(perChannel))
        FollowingFeedItem(
          episode: episode.copyWith(
            podcastName: episode.podcastName.trim().isNotEmpty
                ? episode.podcastName
                : channel.name,
            imageUrl: episode.imageUrl.trim().isNotEmpty
                ? episode.imageUrl
                : channel.imageUrl,
            userId: publisherId.isNotEmpty
                ? publisherId
                : (episode.userId ?? channel.id),
          ),
          publisherId: publisherId.isNotEmpty ? publisherId : channel.id,
          channelName: channel.name,
          channelImageUrl: channel.imageUrl,
        ),
    ];
  }

  Future<List<EpisodeModel>> _loadRssEpisodes(
    String feedUrl, {
    required String userId,
  }) async {
    try {
      // Always revalidate so "New from Following" picks up brand-new RSS items.
      final parsed = await RssParser.parseRss(
        feedUrl,
        userId: userId,
        limit: rssFetchLimit,
        bypassHttpCache: true,
      );
      final listable = [
        for (final episode in parsed)
          if (episode.isListableEpisode) episode,
      ];
      if (listable.isNotEmpty) {
        await _rssCache.cacheEpisodeModels(feedUrl, listable);
        return listable;
      }
    } catch (_) {}

    try {
      final cached = await _rssCache.getCachedEpisodeModels(feedUrl);
      if (cached == null) return const [];
      return cached
          .where((e) => e.isListableEpisode)
          .take(rssFetchLimit)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static String _dedupeKey(EpisodeModel episode) {
    final media = RssParser.normalizedMediaUrl(episode.mediaUrl);
    if (media.isNotEmpty) return 'm:$media';
    return 'u:${episode.uuid.trim()}';
  }

  static int _byNewest(EpisodeModel a, EpisodeModel b) {
    final aAt = a.publishedAt;
    final bAt = b.publishedAt;
    if (aAt != null && bAt != null) return bAt.compareTo(aAt);
    if (aAt != null) return -1;
    if (bAt != null) return 1;
    return b.uuid.compareTo(a.uuid);
  }
}
