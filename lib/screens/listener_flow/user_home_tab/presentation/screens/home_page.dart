import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/global/audio_player.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/podacst_chips.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/podcast_content.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/search_lang_row.dart';
import '../../../../../core/global/podcast_cache_manager.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_texts.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../../../core/utils/enums.dart';
import '../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../user_fav_tab/presentation/controller/fav_state.dart';
import '../../data/models/popular_content_model.dart';
import '../controller/home_bloc.dart';
import '../controller/home_event.dart';
import '../controller/home_state.dart';

class PodcastHomePage extends StatefulWidget {
  final List<String> categories;
  final Function(EpisodeModel episode,int duration) onSelectNew;

  const PodcastHomePage({
    super.key,
    required this.categories,
    required this.onSelectNew,
  });

  @override
  State<PodcastHomePage> createState() => _PodcastHomePageState();
}

class _PodcastHomePageState extends State<PodcastHomePage>
    with TickerProviderStateMixin {
  ListeningCategory? selectedCategory;
  bool isEnglish = false;

  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  Timer? _debounce;
  int currentPage = 1;
  final int limitPerPage = 10;
  final int maxPages = 20;
  bool isLoadingMore = false;
  bool isPlaying = false;
  Timer? _progressSaveTimer;

  EpisodeModel? selectedPodcast;

  @override
  void initState() {
    super.initState();
    _initScrollListener();
    _initCategory();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _debounce?.cancel();
    _progressSaveTimer?.cancel();
    super.dispose();
  }

  void _initScrollListener() {
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 150 &&
          !isLoadingMore &&
          _searchController.text.isEmpty &&
          currentPage < maxPages) {
        _fetchPodcasts(loadNextPage: true);
      }
    });
  }

  void _initCategory() {
    if (widget.categories.isEmpty) return;
    final randomCategoryName = (widget.categories..shuffle()).first;
    selectedCategory = ListeningCategory.values.firstWhere(
      (cat) => cat.name.toLowerCase() == randomCategoryName.toLowerCase(),
      orElse: () => ListeningCategory.podcasts,
    );
    _fetchPodcasts();
  }

  void _fetchPodcasts({bool loadNextPage = false}) {
    if (selectedCategory == null || selectedCategory!.genres.isEmpty) return;

    if (loadNextPage) {
      if (currentPage >= maxPages) return;
      setState(() {
        currentPage++;
        isLoadingMore = true;
      });
    } else {
      currentPage = 1;
    }

    context.read<HomeBloc>().add(
      GetPodcastPopular(
        category: selectedCategory!.genres,
        lang: _getLangCode(),
        page: currentPage,
        limit: limitPerPage,
      ),
    );

    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) setState(() => isLoadingMore = false);
    });
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (value.isEmpty) {
        _fetchPodcasts();
      } else {
        context.read<HomeBloc>().add(
          GetPodcastSearchEvent(value, _getLangCode()),
        );
      }
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _fetchPodcasts();
  }

  void _changeLanguage() {
    setState(() => isEnglish = !isEnglish);
    currentPage = 1;
    _fetchPodcasts();
  }

  void _selectCategory(ListeningCategory category) {
    if (selectedCategory == category) return;
    setState(() {
      selectedCategory = category;
      currentPage = 1;
      isLoadingMore = false;
      _searchController.clear();
    });
    _fetchPodcasts();
  }

  Future<void> _onPodcastSelected(EpisodeModel podcast) async {
    _progressSaveTimer?.cancel();
    final cache = PodcastCacheManager();

    final homeBloc = context.read<HomeBloc>();

    if (selectedPodcast == podcast) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Row(
            children: [
              const Icon(Icons.info_outline, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  AppTexts.alreadyPlaying,
                  style: AppTextStyles.font14White.copyWith(fontSize: 12),
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    } else {
      await GlobalAudioPlayer.instance.setUrl(podcast.audioUrl);
      final savedProgress = await cache.getProgress(podcast.uuid);

      if (savedProgress != null) {
        await GlobalAudioPlayer.instance.seek(savedProgress);
      }

      GlobalAudioPlayer.instance.play();
      setState(() {
        selectedPodcast = podcast;
        isPlaying = true;
      });

      widget.onSelectNew(podcast,0);

      _startProgressTimer(podcast, cache);
    }

    final userId = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (userId.isNotEmpty) {
      final position = await GlobalAudioPlayer.instance.getPosition();
      homeBloc.add(
        SaveLastListenEvent(
          episodeModel: podcast,
          uid: userId,
          progress: position,
        ),
      );
    }
  }

  void _startProgressTimer(EpisodeModel podcast, PodcastCacheManager cache) {
    _progressSaveTimer?.cancel();
    _progressSaveTimer = Timer.periodic(const Duration(seconds: 5), (
      timer,
    ) async {
      final position = await GlobalAudioPlayer.instance.getPosition();
      await cache.saveProgress(podcast.uuid, position);
    });
  }

  String _getLangCode() => isEnglish ? "ENGLISH" : "ARABIC";

  Future<void> _onRefresh() async {
    _initScrollListener();
    _initCategory();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          child: BlocListener<HomeBloc, HomeState>(
            listenWhen: (prev, curr) =>
                prev.lastListenEntity != curr.lastListenEntity,
            listener: (context, state) {
              final last = state.lastListenEntity;
              if (last?.episodeModel != null) {
                setState(() => selectedPodcast = last!.episodeModel);
              }
            },
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                100 + MediaQuery.of(context).padding.bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SearchLangRow(
                    isEnglish: isEnglish,
                    changeLang: _changeLanguage,
                    clearSearch: _clearSearch,
                    searchController: _searchController,
                    onSearchChanged: _onSearchChanged,
                  ),
                  const SizedBox(height: 15),
                  Text(AppTexts.cats, style: AppTextStyles.font16Black),
                  const SizedBox(height: 10),
                  if (selectedCategory != null)
                    PodcastChips(
                      selectedCategory: selectedCategory!,
                      selectCategory: _selectCategory,
                    ),
                  const SizedBox(height: 20),
                  Text(
                    _searchController.text.isEmpty
                        ? AppTexts.popularNow
                        : AppTexts.searchResults,
                    style: AppTextStyles.font16Black,
                  ),
                  const SizedBox(height: 10),
                  BlocBuilder<FavBloc, FavState>(
                    builder: (context, state) {
                      return PodcastContent(
                        searchController: _searchController,
                        currentPage: currentPage,
                        onSelected: _onPodcastSelected,
                        isLoadingMore: isLoadingMore,
                        isPlaying: isPlaying,
                        selectedPodcast: selectedPodcast,
                        favUUIDS: state.favListUUIDS,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
