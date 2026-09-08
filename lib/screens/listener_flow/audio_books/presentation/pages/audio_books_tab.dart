import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/monetization/premium_state.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/nav_shape.dart';
import 'package:liste/core/widgets/scroll_to_top_button.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/widgets/quran_empty_state.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/widgets/quran_header.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/widgets/quran_juz_filters.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/widgets/quran_reciter_filters.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/widgets/quran_playlist_bar.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/widgets/quran_search_bar.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/widgets/quran_surah_tile.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_section_header.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/pages/quran_premium_tools.dart';
import 'package:liste/screens/listener_flow/audio_books/quran_playback.dart';
import 'package:quran/quran.dart' as quran;

class QuranTab extends StatefulWidget {
  final Function(
    EpisodeModel episode,
    Duration duration,
    List<EpisodeModel> episodes,
  ) onSelectNew;
  final int? Function()? playingQuranSurah;

  const QuranTab({
    super.key,
    required this.onSelectNew,
    this.playingQuranSurah,
  });

  @override
  State<QuranTab> createState() => QuranTabState();
}

class QuranTabState extends State<QuranTab> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  int? _selectedJuz;
  QuranReciter _reciter = QuranReciterStore.selected;
  List<int> filteredSurahIndices = List.generate(114, (index) => index + 1);
  bool _selectionMode = false;
  final Set<int> _selectedSurahs = {};
  bool _showScrollToTop = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadReciter();
  }

  Future<void> _loadReciter() async {
    await QuranReciterStore.load();
    if (!mounted) return;
    _applyAccessibleReciter(QuranReciterStore.selected);
  }

  bool get _isPremium {
    try {
      return context.read<PremiumCubit>().state.isPremium;
    } catch (_) {
      return false;
    }
  }

  void _applyAccessibleReciter(QuranReciter reciter) {
    final next = reciter.isLockedFor(_isPremium)
        ? kDefaultQuranReciter
        : reciter;
    setState(() => _reciter = next);
    if (next.id != QuranReciterStore.selected.id) {
      QuranReciterStore.setReciter(next);
    }
  }

  Future<void> _onReciterSelected(QuranReciter reciter) async {
    if (reciter.isLockedFor(_isPremium)) {
      Toasts.displayToast(AppTexts.premiumReciterLocked);
      if (mounted) context.push(Routes.premium);
      return;
    }
    if (_reciter.id == reciter.id) return;
    setState(() => _reciter = reciter);
    await QuranReciterStore.setReciter(reciter);
    if (!mounted) return;
    final surah = widget.playingQuranSurah?.call();
    if (surah != null) {
      _playSingle(surah);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final shouldShow = _scrollController.position.pixels > 420;
    if (shouldShow != _showScrollToTop && mounted) {
      setState(() => _showScrollToTop = shouldShow);
    }
  }

  void scrollToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  void _applyFilters() {
    final query = _searchController.text.trim();
    var indices = List<int>.generate(114, (index) => index + 1);

    final juz = _selectedJuz;
    if (juz != null) {
      final surahsInJuz = quran.getSurahAndVersesFromJuz(juz).keys.toList()
        ..sort();
      indices = surahsInJuz;
    }

    if (query.isNotEmpty) {
      final lower = query.toLowerCase();
      indices = indices
          .where(
            (index) =>
                quran.getSurahName(index).toLowerCase().contains(lower) ||
                quran.getSurahNameArabic(index).contains(query),
          )
          .toList();
    }

    setState(() => filteredSurahIndices = indices);
  }

  void _filterSurahs(String _) => _applyFilters();

  void _clearSearch() {
    _searchController.clear();
    _applyFilters();
  }

  void _onJuzSelected(int? juz) {
    if (_selectedJuz == juz) return;
    setState(() => _selectedJuz = juz);
    _applyFilters();
  }

  EpisodeModel _episodeForSurah(int surahNumber) =>
      episodeForSurah(surahNumber, reciter: _reciter);

  void _playSingle(int surahNumber) {
    final episode = _episodeForSurah(surahNumber);
    widget.onSelectNew(
      episode,
      Duration.zero,
      allQuranSurahEpisodes(reciter: _reciter),
    );
  }

  void _enterSelectionMode([int? initialSurah]) {
    setState(() {
      _selectionMode = true;
      if (initialSurah != null) {
        _selectedSurahs.add(initialSurah);
      }
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _selectionMode = false;
      _selectedSurahs.clear();
    });
  }

  void _toggleSurahSelection(int surahNumber) {
    setState(() {
      if (_selectedSurahs.contains(surahNumber)) {
        _selectedSurahs.remove(surahNumber);
      } else {
        _selectedSurahs.add(surahNumber);
      }
    });
  }

  bool get _allVisibleSelected =>
      filteredSurahIndices.isNotEmpty &&
      filteredSurahIndices.every(_selectedSurahs.contains);

  void _toggleSelectAllVisible() {
    setState(() {
      if (_allVisibleSelected) {
        _selectedSurahs.removeAll(filteredSurahIndices);
      } else {
        _selectedSurahs.addAll(filteredSurahIndices);
      }
    });
  }

  void _playPlaylist() {
    if (_selectedSurahs.isEmpty) return;

    final sorted = _selectedSurahs.toList()..sort();
    final episodes = sorted.map(_episodeForSurah).toList();
    widget.onSelectNew(episodes.first, Duration.zero, episodes);
    _exitSelectionMode();
  }

  void _onSurahTap(int surahNumber) {
    if (_selectionMode) {
      _toggleSurahSelection(surahNumber);
      return;
    }
    _playSingle(surahNumber);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final navClearance = ListenerBottomNavBar.clearance(bottomInset);
    // Playlist bar content (~120) + gap above the floating nav.
    const playlistBarHeight = 128.0;
    final listBottomPadding =
        _selectionMode ? navClearance + playlistBarHeight + 16 : navClearance + 24;

    return BlocListener<PremiumCubit, PremiumState>(
      listenWhen: (prev, next) => prev.isPremium != next.isPremium,
      listener: (context, state) {
        if (!state.isPremium && _reciter.requiresPremium) {
          _applyAccessibleReciter(kDefaultQuranReciter);
          final surah = widget.playingQuranSurah?.call();
          if (surah != null) _playSingle(surah);
        }
      },
      child: Theme(
        data: HomePageTheme.pageTheme(context),
        child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        body: Stack(
          children: [
            Positioned(
              top: -90,
              left: -50,
              child: IgnorePointer(
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.amber.withValues(
                          alpha: HomePageTheme.isDark ? 0.22 : 0.2,
                        ),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(
                    child: QuranHeader(
                      surahCount: filteredSurahIndices.length,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => openQuranPremiumHub(
                                context,
                                reciter: _reciter,
                                onSelectNew: widget.onSelectNew,
                              ),
                              icon: const Icon(Icons.workspace_premium_rounded),
                              label: Text(
                                AppTexts.premiumQuranTools,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.tonalIcon(
                              onPressed: () => openQuranMushaf(
                                context,
                                reciter: _reciter,
                                onSelectNew: widget.onSelectNew,
                              ),
                              icon: const Icon(Icons.auto_stories_rounded),
                              label: Text(
                                AppTexts.premiumMushafOpen,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: QuranSearchBar(
                      controller: _searchController,
                      query: _searchController.text,
                      onChanged: _filterSurahs,
                      onClear: _clearSearch,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: QuranReciterFilters(
                      selected: _reciter,
                      onSelected: _onReciterSelected,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: QuranJuzFilters(
                      selectedJuz: _selectedJuz,
                      onSelected: _onJuzSelected,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 12, 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: HomeSectionHeader(
                              title: _selectedJuz == null
                                  ? AppTexts.quran
                                  : AppTexts.quranJuzN(_selectedJuz!),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              if (_selectionMode) {
                                _exitSelectionMode();
                              } else {
                                _enterSelectionMode();
                              }
                            },
                            icon: Icon(
                              _selectionMode
                                  ? Icons.close_rounded
                                  : Icons.playlist_add_check_rounded,
                              size: 18,
                              color: AppColors.amberTwo,
                            ),
                            label: Text(
                              _selectionMode
                                  ? AppTexts.cancel
                                  : AppTexts.quranSelectSurahs,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.amberTwo,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (filteredSurahIndices.isEmpty)
                    const SliverFillRemaining(child: QuranEmptyState())
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(20, 8, 20, listBottomPadding),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final surahNumber = filteredSurahIndices[index];
                            final episode = _episodeForSurah(surahNumber);

                            return QuranSurahTile(
                              surahNumber: surahNumber,
                              surahNameEn: quran.getSurahName(surahNumber),
                              surahNameAr:
                                  quran.getSurahNameArabic(surahNumber),
                              versesCount: quran.getVerseCount(surahNumber),
                              place: quran.getPlaceOfRevelation(surahNumber),
                              episode: episode,
                              selectionMode: _selectionMode,
                              isSelected:
                                  _selectedSurahs.contains(surahNumber),
                              onTap: () => _onSurahTap(surahNumber),
                              onLongPress: _selectionMode
                                  ? null
                                  : () => _enterSelectionMode(surahNumber),
                            );
                          },
                          childCount: filteredSurahIndices.length,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (_selectionMode)
              Positioned(
                left: 0,
                right: 0,
                bottom: navClearance,
                child: QuranPlaylistBar(
                  selectedCount: _selectedSurahs.length,
                  allVisibleSelected: _allVisibleSelected,
                  onPlay: _playPlaylist,
                  onToggleSelectAll: _toggleSelectAllVisible,
                  onCancel: _exitSelectionMode,
                ),
              ),
            if (!_selectionMode)
              ScrollToTopButton(
                visible: _showScrollToTop,
                onPressed: scrollToTop,
                bottom: navClearance,
              ),
          ],
        ),
      ),
      ),
    );
  }
}
