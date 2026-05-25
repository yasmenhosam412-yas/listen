import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
import 'package:quran/quran.dart' as quran;
import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../../../core/utils/app_texts.dart';
import '../../../../../core/utils/paddings.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';
import '../../../widgets/listener_joy_banner.dart';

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

  void _filterSurahs(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredSurahIndices = List.generate(114, (index) => index + 1);
      } else {
        filteredSurahIndices = List.generate(114, (index) => index + 1)
            .where((index) =>
                quran.getSurahName(index).toLowerCase().contains(query.toLowerCase()) ||
                quran.getSurahNameArabic(index).contains(query))
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(context),
          const ListenerJoyBannerSliver(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
          ),
          SliverToBoxAdapter(
            child: _buildSearchBar(context),
          ),
          _buildSurahList(context),
          const SliverToBoxAdapter(
            child: SizedBox(height: 120),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 200.0,
      floating: false,
      pinned: true,
      backgroundColor: AppColors.primary2,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          "القرآن الكريم",
          style: AppTextStyles.font16White.copyWith(
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        background: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.primary2,
                    AppColors.primary2.withValues(alpha: 0.8),
                  ],
                ),
              ),
            ),
            Positioned(
              right: -50,
              top: -50,
              child: Opacity(
                opacity: 0.1,
                child: const Icon(
                  Icons.menu_book,
                  size: 250,
                  color: Colors.white,
                ),
              ),
            ),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 20),
                  const Icon(
                    Icons.auto_stories,
                    size: 60,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    AppTexts.holyQuran,
                    style: AppTextStyles.font14White.copyWith(
                      letterSpacing: 2,
                      fontSize: 16,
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

  Widget _buildSearchBar(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.all(AppPadding.medium),
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: isDark ? Border.all(color: theme.dividerColor) : null,
        ),
        child: TextField(
          controller: _searchController,
          onChanged: _filterSurahs,
          style: TextStyle(color: isDark ? Colors.white : Colors.black),
          decoration: InputDecoration(
            hintText: AppTexts.searchSurahHint,
            hintStyle: TextStyle(color: Colors.grey[400]),
            prefixIcon: const Icon(Icons.search, color: AppColors.primary2),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          ),
        ),
      ),
    );
  }

  Widget _buildSurahList(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    if (filteredSurahIndices.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search_off, size: 80, color: Colors.grey[300]),
              const SizedBox(height: 16),
              Text(
                AppTexts.noSurahFound,
                style: (isDark ? AppTextStyles.font14White : AppTextStyles.font14Black).copyWith(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppPadding.medium),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final surahNumber = filteredSurahIndices[index];
            final surahNameAr = quran.getSurahNameArabic(surahNumber);
            final surahNameEn = quran.getSurahName(surahNumber);
            final versesCount = quran.getVerseCount(surahNumber);
            final place = quran.getPlaceOfRevelation(surahNumber);
            final uuid = "quran_$surahNumber";

            final episode = EpisodeModel(
              uuid: uuid,
              title: surahNameAr,
              description: AppTexts.surahDescription(
                surahNameEn,
                '$versesCount',
              ),
              mediaUrl: quran.getAudioURLBySurah(surahNumber),
              imageUrl:
                  "https://cloud.fayezsoft.com/api/v1/file/get/569a9b3a-231a-4523-9366-417277685a42.png",
            );

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.dividerColor),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.1 : 0.02),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                onTap: () {
                  widget.onSelectNew(
                    episode,
                    Duration.zero,
                    [],
                  );
                },
                leading: Container(
                  width: 45,
                  height: 45,
                  decoration: BoxDecoration(
                    color: AppColors.primary2.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      surahNumber.toString(),
                      style: AppTextStyles.font14Black.copyWith(
                        color: AppColors.primary2,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                title: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        surahNameEn,
                        style: (isDark ? AppTextStyles.font14White : AppTextStyles.font14Black).copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        surahNameAr,
                        textAlign: TextAlign.right,
                        style: (isDark ? AppTextStyles.font14White : AppTextStyles.font14Black).copyWith(
                          color: AppColors.primary2,
                          fontFamily: 'Amiri',
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Row(
                    children: [
                      Icon(Icons.location_on_outlined, size: 12, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text(
                        place,
                        style: TextStyle(color: Colors.grey[600], fontSize: 10),
                      ),
                      const SizedBox(width: 12),
                      Icon(Icons.format_list_numbered, size: 12, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text(
                        "$versesCount Verses",
                        style: TextStyle(color: Colors.grey[600], fontSize: 10),
                      ),
                    ],
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    BlocBuilder<FavBloc, FavState>(
                      builder: (context, state) {
                        final isFav = state.favListUUIDS.contains(uuid);
                        return IconButton(
                          onPressed: () {
                            context.read<FavBloc>().add(
                              ToggleFavEvent(episode: episode, podcastSerisec: const []),
                            );
                          },
                          icon: Icon(
                            isFav ? Icons.favorite : Icons.favorite_border,
                            color: isFaved(isFav) ? Colors.red : Colors.grey,
                            size: 24,
                          ),
                        );
                      },
                    ),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary2,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
          childCount: filteredSurahIndices.length,
        ),
      ),
    );
  }

  bool isFaved(bool isFav) => isFav;
}
