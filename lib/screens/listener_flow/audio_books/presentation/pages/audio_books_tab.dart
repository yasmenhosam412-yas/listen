import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/widgets/quran_empty_state.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/widgets/quran_header.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/widgets/quran_search_bar.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/widgets/quran_surah_tile.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:quran/quran.dart' as quran;

class QuranTab extends StatefulWidget {
  final Function(
    EpisodeModel episode,
    Duration duration,
    List<EpisodeModel> episodes,
  )
  onSelectNew;

  const QuranTab({super.key, required this.onSelectNew});

  @override
  State<QuranTab> createState() => _QuranTabState();
}

class _QuranTabState extends State<QuranTab> {
  final TextEditingController _searchController = TextEditingController();
  List<int> filteredSurahIndices = List.generate(114, (index) => index + 1);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterSurahs(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredSurahIndices = List.generate(114, (index) => index + 1);
      } else {
        filteredSurahIndices = List.generate(114, (index) => index + 1)
            .where(
              (index) =>
                  quran.getSurahName(index).toLowerCase().contains(
                    query.toLowerCase(),
                  ) ||
                  quran.getSurahNameArabic(index).contains(query),
            )
            .toList();
      }
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _filterSurahs('');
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
      data: HomePageTheme.lightTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        body: SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: QuranHeader(surahCount: filteredSurahIndices.length),
              ),
              SliverToBoxAdapter(
                child: QuranSearchBar(
                  controller: _searchController,
                  query: _searchController.text,
                  onChanged: _filterSurahs,
                  onClear: _clearSearch,
                ),
              ),
              if (filteredSurahIndices.isEmpty)
                const SliverFillRemaining(child: QuranEmptyState())
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final surahNumber = filteredSurahIndices[index];
                      final episode = _episodeForSurah(surahNumber);

                      return QuranSurahTile(
                        surahNumber: surahNumber,
                        surahNameEn: quran.getSurahName(surahNumber),
                        surahNameAr: quran.getSurahNameArabic(surahNumber),
                        versesCount: quran.getVerseCount(surahNumber),
                        place: quran.getPlaceOfRevelation(surahNumber),
                        episode: episode,
                        onTap: () => widget.onSelectNew(
                          episode,
                          Duration.zero,
                          [],
                        ),
                      );
                    }, childCount: filteredSurahIndices.length),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
