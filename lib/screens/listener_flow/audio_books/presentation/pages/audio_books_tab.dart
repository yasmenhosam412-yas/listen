import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/widgets/quran_empty_state.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/widgets/quran_header.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/widgets/quran_juz_filters.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/widgets/quran_search_bar.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/widgets/quran_surah_tile.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_section_header.dart';
import 'package:quran/quran.dart' as quran;

class QuranTab extends StatefulWidget {
  final Function(
    EpisodeModel episode,
    Duration duration,
    List<EpisodeModel> episodes,
  ) onSelectNew;

  const QuranTab({super.key, required this.onSelectNew});

  @override
  State<QuranTab> createState() => _QuranTabState();
}

class _QuranTabState extends State<QuranTab> {
  final TextEditingController _searchController = TextEditingController();
  int? _selectedJuz;
  List<int> filteredSurahIndices = List.generate(114, (index) => index + 1);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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

  EpisodeModel _episodeForSurah(int surahNumber) {
    final surahNameAr = quran.getSurahNameArabic(surahNumber);
    final surahNameEn = quran.getSurahName(surahNumber);
    final versesCount = quran.getVerseCount(surahNumber);

    return EpisodeModel(
      uuid: 'quran_$surahNumber',
      title: surahNameAr,
      description: AppTexts.surahDescription(surahNameEn, '$versesCount'),
      mediaUrl: quran.getAudioURLBySurah(surahNumber),
      imageUrl: '',
      source: 'Quran',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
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
                        AppColors.primary.withValues(
                          alpha: HomePageTheme.isDark ? 0.2 : 0.14,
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
                    child: QuranSearchBar(
                      controller: _searchController,
                      query: _searchController.text,
                      onChanged: _filterSurahs,
                      onClear: _clearSearch,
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
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                      child: HomeSectionHeader(
                        title: _selectedJuz == null
                            ? AppTexts.quran
                            : AppTexts.quranJuzN(_selectedJuz!),
                      ),
                    ),
                  ),
                  if (filteredSurahIndices.isEmpty)
                    const SliverFillRemaining(child: QuranEmptyState())
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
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
                              onTap: () => widget.onSelectNew(
                                episode,
                                Duration.zero,
                                [],
                              ),
                            );
                          },
                          childCount: filteredSurahIndices.length,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
