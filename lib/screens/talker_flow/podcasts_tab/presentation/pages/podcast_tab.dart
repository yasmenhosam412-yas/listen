import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/global/rss_cache_manager.dart';
import 'package:liste/core/helpers/rss_parser.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_state.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/widgets/podcast_card.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../../../../../core/routes/routes.dart';
import '../../../../../core/utils/bloc_enum.dart';
import '../../../../../core/utils/toasts.dart';
import '../manager/podcast_bloc.dart';

class PodcastTab extends StatefulWidget {
  const PodcastTab({super.key});

  @override
  State<PodcastTab> createState() => _PodcastTabState();
}

class _PodcastTabState extends State<PodcastTab> {
  List<PodcastEpisodePublishModel> _expandedItems = [];
  bool _isLoadingRss = false;
  String? _lastPublishedUuids;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _expandRssItems(List<PodcastEpisodePublishModel> items) async {
    if (items.isEmpty) {
      if (mounted) {
        setState(() {
          _expandedItems = [];
          _isLoadingRss = false;
        });
      }
      return;
    }

    bool hasRss = items.any((e) => e.contentType == ContentType.rss);
    if (!hasRss) {
      if (mounted) {
        setState(() {
          _expandedItems = items;
          _isLoadingRss = false;
        });
      }
      return;
    }

    if (mounted) setState(() => _isLoadingRss = true);

    final List<PodcastEpisodePublishModel> result = [];
    final Map<String, PodcastEpisodePublishModel> firestoreMap = {
      for (var e in items)
        if (e.contentType != ContentType.rss) e.uuid: e,
    };
    final Map<String, PodcastEpisodePublishModel> firestoreByMediaUrl = {
      for (var e in items)
        if (e.contentType != ContentType.rss && e.mediaUrl.isNotEmpty)
          e.mediaUrl: e,
    };
    final Set<String> processedUuids = {};

    for (var item in items) {
      if (item.contentType != ContentType.rss) continue;

      try {
        final cached = await RssCacheManager().getCachedPodcastEpisodes(
          item.mediaUrl,
        );

        List<PodcastEpisodePublishModel> episodes;
        if (cached != null) {
          episodes = cached;
        } else {
          final parsed = await RssParser.parseRss(
            item.mediaUrl,
            userId: item.userId.isNotEmpty ? item.userId : null,
          );
          episodes = parsed
              .map(
                (ep) => PodcastEpisodePublishModel(
                  imageUrl: ep.imageUrl.isNotEmpty ? ep.imageUrl : item.imageUrl,
                  title: ep.title,
                  desc: ep.description,
                  mediaUrl: ep.mediaUrl,
                  userId: ep.userId ?? item.userId,
                  uuid: ep.uuid,
                  category: item.category,
                  contentType: ContentType.audio,
                  reviewMdoel: [],
                ),
              )
              .toList();

          await RssCacheManager().cachePodcastEpisodes(item.mediaUrl, episodes);
        }

        for (var ep in episodes) {
          if (processedUuids.contains(ep.uuid)) continue;
          processedUuids.add(ep.uuid);

          final existing =
              firestoreMap[ep.uuid] ?? firestoreByMediaUrl[ep.mediaUrl];
          result.add(
            ep.copyWith(
              stats: existing?.stats,
              interactions: existing?.interactions,
              reviewMdoel: existing?.reviewMdoel,
              notificationsDisabled: existing?.notificationsDisabled ?? false,
            ),
          );
        }
      } catch (e) {
        debugPrint("Error expanding RSS: $e");
      }
    }

    for (var item in items) {
      if (item.contentType != ContentType.rss &&
          !processedUuids.contains(item.uuid)) {
        result.add(item);
        processedUuids.add(item.uuid);
      }
    }

    if (mounted) {
      setState(() {
        _expandedItems = result;
        _isLoadingRss = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    context.locale;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<PodcastBloc, PodcastTalkerState>(
          listener: (context, state) {
            final currentUuids = state.published.map((e) => e.uuid).join(',');

            if (_lastPublishedUuids != currentUuids) {
              _lastPublishedUuids = currentUuids;
              _expandRssItems(state.published);
            } else if (state.requestState == RequestState.loaded &&
                _expandedItems.isNotEmpty) {
              setState(() {
                _expandedItems = _expandedItems.map((expanded) {
                  final freshMatches = state.published.where(
                    (p) => p.uuid == expanded.uuid,
                  );
                  if (freshMatches.isNotEmpty) {
                    final fresh = freshMatches.first;
                    return expanded.copyWith(
                      notificationsDisabled: fresh.notificationsDisabled,
                      stats: fresh.stats,
                      interactions: fresh.interactions,
                      reviewMdoel: fresh.reviewMdoel,
                      isLiked: fresh.isLiked,
                      isCommented: fresh.isCommented,
                      isReviewed: fresh.isReviewed,
                      isViewed: fresh.isViewed,
                    );
                  }
                  return expanded;
                }).toList();
              });
            }
          },
          builder: (context, state) {
            final isInitialLoading = state.requestState == RequestState.loading;

            final allEpisodes = isInitialLoading
                ? _getMockList()
                : (_expandedItems.isNotEmpty || _lastPublishedUuids != null
                    ? _expandedItems
                    : state.published);

            final listToDisplay = allEpisodes.where((ep) {
              return ep.title.toLowerCase().contains(_searchQuery.toLowerCase());
            }).toList();

            return Column(
              children: [
                _buildSearchField(isDark),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      context.read<PodcastBloc>().add(GetPublishEpisodeTalkerEvent());
                    },
                    backgroundColor: theme.colorScheme.surface,
                    color: AppColors.primary2,
                    child: Skeletonizer(
                      enabled: isInitialLoading || _isLoadingRss,
                      child: listToDisplay.isEmpty && !isInitialLoading && !_isLoadingRss
                          ? _buildEmptyState()
                          : GridView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                              itemCount: listToDisplay.length,
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 16,
                                crossAxisSpacing: 16,
                                childAspectRatio: 0.72,
                              ),
                              itemBuilder: (context, index) {
                                final item = listToDisplay[index];
                                return _buildWrappedCard(item, state.published);
                              },
                            ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSearchField(bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() => _searchQuery = value),
        style: isDark ? AppTextStyles.font14White : AppTextStyles.font14Black,
        decoration: InputDecoration(
          hintText: AppTexts.searchPodcasts,
          hintStyle: AppTextStyles.font14Grey,
          prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary2),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          filled: true,
          fillColor: isDark ? Colors.grey.shade900 : Colors.grey.shade100,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  List<PodcastEpisodePublishModel> _getMockList() {
    return List.generate(
      6,
      (index) => PodcastEpisodePublishModel(
        imageUrl: '',
        title: 'Loading Podcast Title',
        desc: 'Loading Description...',
        mediaUrl: '',
        userId: '',
        uuid: '$index',
        category: ListeningCategory.podcasts,
        reviewMdoel: [],
      ),
    );
  }

  Widget _buildWrappedCard(
    PodcastEpisodePublishModel item,
    List<PodcastEpisodePublishModel> published,
  ) {
    final bool isUserOwned = published.any(
      (e) => e.uuid == item.uuid && e.contentType != ContentType.rss,
    );

    return GestureDetector(
      onLongPress: isUserOwned ? () => _showDeleteDialog(item) : null,
      child: PodcastCard(
        episode: item,
        onTap: () {
          context.push(Routes.podcastDetails, extra: item);
        },
      ),
    );
  }

  void _showDeleteDialog(PodcastEpisodePublishModel item) {
    final bloc = context.read<PodcastBloc>();
    showDialog(
      context: context,
      builder: (dialogContext) {
        return BlocConsumer<PodcastBloc, PodcastTalkerState>(
          bloc: bloc,
          listener: (context, state) {
            if (state.requestStateDelete == RequestState.loaded) {
              Navigator.pop(dialogContext);
            }
            if (state.requestStateDelete == RequestState.error) {
              Toasts.displayToast(state.errorMessage);
            }
          },
          builder: (context, state) {
            final isLoading = state.requestStateDelete == RequestState.loading;

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              backgroundColor: Theme.of(dialogContext).colorScheme.surface,
              title: Text(
                AppTexts.deleteE,
                style: (Theme.of(dialogContext).brightness == Brightness.dark
                        ? AppTextStyles.font14White
                        : AppTextStyles.font16Black)
                    .copyWith(fontWeight: FontWeight.w900),
              ),
              content: Text(AppTexts.sureE, style: AppTextStyles.font14Grey),
              actions: [
                TextButton(
                  onPressed: isLoading ? null : () => Navigator.pop(dialogContext),
                  child: Text(
                    AppTexts.cancel,
                    style: const TextStyle(
                      color: Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent.withValues(alpha: 0.1),
                    elevation: 0,
                    foregroundColor: Colors.redAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: isLoading
                      ? null
                      : () {
                          bloc.add(DeletePublishEpisodeTalkerEvent(item.uuid));
                        },
                  child: isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.redAccent,
                          ),
                        )
                      : Text(
                          AppTexts.deletee,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isSearching = _searchQuery.isNotEmpty;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: isDark ? Colors.grey.shade900 : Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 20,
                ),
              ],
            ),
            child: Icon(
              isSearching ? Icons.search_off_rounded : Icons.mic_none_rounded,
              size: 64,
              color: Colors.grey.shade300,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            isSearching ? AppTexts.noResultsFound : AppTexts.noYet,
            style: (isDark ? AppTextStyles.font14White : AppTextStyles.font16Black).copyWith(
              color: isDark ? Colors.white70 : Colors.grey.shade600,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isSearching ? AppTexts.tryAdjustingSearch : AppTexts.yourPodcastsAppearHere,
            style: AppTextStyles.font14Grey,
          ),
        ],
      ),
    );
  }
}
