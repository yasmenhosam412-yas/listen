import 'package:cloud_firestore/cloud_firestore.dart';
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
import 'package:liste/screens/talker_flow/podcasts_tab/data/models/review_model.dart';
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

    List<PodcastEpisodePublishModel> result = [];
    for (var item in items) {
      result.add(item);

      if (item.contentType == ContentType.rss) {
        try {
          // Check Cache First
          final cached = await RssCacheManager().getCachedPodcastEpisodes(
            item.mediaUrl,
          );
          if (cached != null) {
            result.addAll(cached);
            continue;
          }

          final episodes = await RssParser.parseRss(
            item.mediaUrl,
            userId: item.userId,
          );

          List<PodcastEpisodePublishModel> fetchedItems = [];
          for (var ep in episodes) {
            // Fetch interactions from Firebase for each RSS episode
            final interactionDoc = await FirebaseFirestore.instance
                .collection("episode_interactions")
                .doc(ep.uuid)
                .get();

            List<ReviewModel> reviews = [];
            int revCount = 0;
            int likes = 0;
            int views = 0;
            int completions = 0;

            if (interactionDoc.exists) {
              final data = interactionDoc.data()!;
              revCount = data['reviews_count'] ?? 0;
              likes = data['likes'] ?? 0;
              views = data['viewers'] ?? 0;
              completions = data['completions'] ?? 0;

              final revSnap = await interactionDoc.reference
                  .collection("reviews")
                  .get();
              reviews = revSnap.docs
                  .map((d) => ReviewModel.fromMap(d.data()))
                  .toList();
            }

            fetchedItems.add(
              PodcastEpisodePublishModel(
                imageUrl: ep.imageUrl.isNotEmpty ? ep.imageUrl : item.imageUrl,
                title: ep.title,
                desc: ep.description,
                mediaUrl: ep.mediaUrl,
                userId: ep.userId ?? item.userId,
                uuid: ep.uuid,
                category: item.category,
                contentType: ContentType.audio,
                reviewsCount: revCount,
                viewers: views,
                completions: completions,
                likes: likes,
                reviewMdoel: reviews,
              ),
            );
          }

          if (fetchedItems.isNotEmpty) {
            result.addAll(fetchedItems);
            await RssCacheManager().cachePodcastEpisodes(
              item.mediaUrl,
              fetchedItems,
            );
          }
        } catch (e) {
          debugPrint("Error expanding RSS: $e");
        }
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
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          context.read<PodcastBloc>().add(GetPublishEpisodeTalkerEvent());
        },
        backgroundColor: Colors.white,
        color: AppColors.primary2,
        child: BlocConsumer<PodcastBloc, PodcastTalkerState>(
          listener: (context, state) {
            final currentUuids = state.published.map((e) => e.uuid).join(',');
            if (_lastPublishedUuids != currentUuids) {
              _lastPublishedUuids = currentUuids;
              _expandRssItems(state.published);
            }
          },
          builder: (context, state) {
            final isInitialLoading = state.requestState == RequestState.loading;

            final listToDisplay = isInitialLoading
                ? _getMockList()
                : (_expandedItems.isNotEmpty
                      ? _expandedItems
                      : state.published);

            if (listToDisplay.isEmpty && !isInitialLoading && !_isLoadingRss) {
              return _buildEmptyState();
            }

            return Skeletonizer(
              enabled: isInitialLoading || _isLoadingRss,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 20,
                            crossAxisSpacing: 20,
                            childAspectRatio: 0.72,
                          ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final item = listToDisplay[index];
                        return _buildWrappedCard(item, state.published);
                      }, childCount: listToDisplay.length),
                    ),
                  ),
                ],
              ),
            );
          },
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
        reviewsCount: 0,
        viewers: 0,
        completions: 0,
        likes: 0,
        reviewMdoel: [],
      ),
    );
  }

  Widget _buildWrappedCard(
    PodcastEpisodePublishModel item,
    List<PodcastEpisodePublishModel> published,
  ) {
    final bool isRssSource =
        item.contentType == ContentType.rss ||
        !published.any((e) => e.uuid == item.uuid);

    return GestureDetector(
      onLongPress: isRssSource ? null : () => _showDeleteDialog(item),
      onTap: () {
        context.push(Routes.podcastDetails, extra: item);
      },
      child: PodcastCard(item: item),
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
              backgroundColor: Colors.white,
              title: Text(
                AppTexts.deleteE,
                style: AppTextStyles.font16Black.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              content: Text(AppTexts.sureE, style: AppTextStyles.font14Grey),
              actions: [
                TextButton(
                  onPressed: isLoading
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: Text(
                    AppTexts.cancel,
                    style: const TextStyle(
                      color: Colors.black54,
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
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 20,
                ),
              ],
            ),
            child: Icon(
              Icons.mic_none_rounded,
              size: 64,
              color: Colors.grey.shade300,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            AppTexts.noYet,
            style: AppTextStyles.font16Black.copyWith(
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppTexts.yourPodcastsAppearHere,
            style: AppTextStyles.font14Grey,
          ),
        ],
      ),
    );
  }
}
