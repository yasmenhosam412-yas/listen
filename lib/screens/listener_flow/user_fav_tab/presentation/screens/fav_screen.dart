import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/models/fav_model.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/grid_shimmer.dart';

import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../../../core/utils/app_texts.dart';
import '../../../../../core/utils/enums.dart';
import '../../../published_tab/presentation/widgets/video_overlay.dart';

class FavScreen extends StatefulWidget {
  final Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  )
  onSelectNew;

  const FavScreen({super.key, required this.onSelectNew});

  @override
  State<FavScreen> createState() => _FavScreenState();
}

class _FavScreenState extends State<FavScreen> {
  EpisodeModel? selectedPodcast;
  String _searchQuery = '';
  bool _quranOnly = false;

  @override
  void initState() {
    super.initState();
    context.read<FavBloc>().add(GetAllFav());
  }

  @override
  Widget build(BuildContext context) {
    context.locale;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        toolbarHeight: 72,
        surfaceTintColor: Colors.transparent,
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppTexts.favourites,
              style:
                  (isDark ? AppTextStyles.font14White : AppTextStyles.font14Black)
                      .copyWith(fontSize: 24, fontWeight: FontWeight.w900),
            ),
            Text(
              _quranOnly ? "Filtered: Quran only" : "All saved favorites",
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white60 : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
      body: BlocBuilder<FavBloc, FavState>(
        builder: (context, state) {
          if (state.requestState == RequestState.loading &&
              state.favListEoisodes.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(8.0),
              child: GridShimmer(),
            );
          }

          if (state.error != null && state.favListEoisodes.isEmpty) {
            return Center(
              child: Text(
                state.error!,
                style: const TextStyle(color: Colors.red),
              ),
            );
          }

          if (state.favListEoisodes.isEmpty &&
              state.requestState == RequestState.loaded) {
            return _buildEmptyState();
          }

          final allFavs = state.favListEoisodes;
          final visibleItems = allFavs.where((favItem) {
            final series = _mapToSeries(favItem);
            final episode = _mapToEpisode(favItem, series);
            final isQuran = _isQuranEpisode(episode);
            if (_quranOnly && !isQuran) return false;
            if (_searchQuery.isEmpty) return true;
            final query = _searchQuery.toLowerCase().trim();
            final title = episode.title.toLowerCase();
            final description = episode.description.toLowerCase();
            return title.contains(query) || description.contains(query);
          }).toList();

          return Column(
            children: [
              _buildControls(),
              Expanded(child: _buildFavoritesGrid(visibleItems)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildControls() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: TextField(
              onChanged: (value) => setState(() => _searchQuery = value),
              style: TextStyle(color: isDark ? Colors.white : Colors.black),
              decoration: InputDecoration(
                hintText: "${AppTexts.search} ${AppTexts.podcasts}",
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () => setState(() => _searchQuery = ''),
                        icon: const Icon(Icons.close_rounded),
                      ),
                filled: true,
                fillColor: isDark ? Colors.grey.shade900 : Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              FilterChip(
                label: const Text("Quran only"),
                avatar: Icon(
                  Icons.menu_book_rounded,
                  size: 16,
                  color: _quranOnly ? AppColors.primary2 : Colors.grey.shade500,
                ),
                selected: _quranOnly,
                onSelected: (value) => setState(() => _quranOnly = value),
                selectedColor: AppColors.primary2.withValues(alpha: 0.15),
                checkmarkColor: AppColors.primary2,
                side: BorderSide(
                  color: _quranOnly ? AppColors.primary2 : Colors.grey.shade400,
                ),
              ),
              const SizedBox(width: 8),
              if (_searchQuery.isNotEmpty || _quranOnly)
                TextButton(
                  onPressed: () => setState(() {
                    _searchQuery = '';
                    _quranOnly = false;
                  }),
                  child: const Text("Clear filters"),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFavoritesGrid(List<FavModel> items) {
    if (items.isEmpty) return _buildEmptyState();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.65,
      ),
      itemBuilder: (context, index) {
        final favItem = items[index];
        final series = _mapToSeries(favItem);
        final episode = _mapToEpisode(favItem, series);
        final seriesEpisodes = favItem.podcastSeries.cast<EpisodeModel>();
        final isYoutube = episode.contentType == ContentType.youtube;
        final isQuran = _isQuranEpisode(episode);

        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            border: isDark ? Border.all(color: theme.dividerColor) : null,
          ),
          child: InkWell(
            onTap: () => _onPodcastSelected(episode, seriesEpisodes),
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CachedNetworkImage(
                          imageUrl: episode.imageUrl,
                          width: double.infinity,
                          height: 120,
                          errorWidget: (context, url, error) {
                            return  Center(child: Image.asset(AppImages.noImage));
                          },
                          placeholder: (context, url) {
                            return const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primary2,
                              ),
                            );
                          },
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            isQuran
                                ? "QURAN"
                                : isYoutube
                                    ? "YOUTUBE"
                                    : "AUDIO",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    episode.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style:
                        (isDark
                                ? AppTextStyles.font14White
                                : AppTextStyles.font14Black)
                            .copyWith(
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                              fontSize: 14,
                            ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Text(
                      episode.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark ? Colors.white60 : Colors.grey.shade600,
                        height: 1.25,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      onPressed: () {
                        context.read<FavBloc>().add(
                          ToggleFavEvent(
                            episode: episode,
                            podcastSerisec: seriesEpisodes,
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.favorite_rounded,
                        color: Colors.red,
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.favorite_border_rounded,
            size: 80,
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
          ),
          const SizedBox(height: 24),
          Text(
            AppTexts.noFavYet,
            textAlign: TextAlign.center,
            style:
                (isDark ? AppTextStyles.font14White : AppTextStyles.font14Black)
                    .copyWith(
                      color: isDark ? Colors.white70 : Colors.grey.shade400,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
          ),
        ],
      ),
    );
  }

  PodcastSeriesModel _mapToSeries(dynamic favItem) {
    return PodcastSeriesModel(
      uuid: favItem.uuid,
      name: favItem.subtitle,
      description: favItem.description,
      imageUrl: favItem.imageUrl,
      episodes: favItem.podcastSeries,
      genres: const [],
      popularityRank: '0',
    );
  }

  EpisodeModel _mapToEpisode(FavModel favItem, PodcastSeriesModel series) {
    final foundEpisode = favItem.podcastSeries.cast<EpisodeModel?>().firstWhere(
      (e) => e?.uuid == favItem.uuid,
      orElse: () => null,
    );

    return foundEpisode ??
        EpisodeModel(
          uuid: favItem.uuid ?? "",
          title: favItem.subtitle ?? "",
          description: favItem.description ?? "",
          mediaUrl: favItem.audioUrl ?? "",
          imageUrl: favItem.imageUrl ?? "",
          rating: 0,
          source: favItem.source,
          contentType:
              (favItem.audioUrl?.contains("youtube") == true ||
                  favItem.audioUrl?.contains("youtu.be") == true)
              ? ContentType.youtube
              : ContentType.audio,
        );
  }

  void _showVideoOverlay(EpisodeModel episode) {
    showDialog(
      context: context,
      builder: (context) => VideoOverlay(activeVideoEpisode: episode),
    );
  }

  bool _isQuranEpisode(EpisodeModel episode) {
    final source = (episode.source ?? "").toLowerCase();
    return episode.uuid.startsWith("quran") || source.contains("quran");
  }

  void _onPodcastSelected(EpisodeModel podcast, List<EpisodeModel> episodes) {
    if (podcast.contentType == ContentType.youtube) {
      _showVideoOverlay(podcast);
      return;
    }

    if (selectedPodcast?.uuid == podcast.uuid) return;

    setState(() => selectedPodcast = podcast);

    widget.onSelectNew(podcast, Duration.zero, episodes);
  }
}
