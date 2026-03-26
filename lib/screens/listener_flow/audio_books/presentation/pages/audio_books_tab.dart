import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_library/quran.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../../../core/utils/paddings.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';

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
  late final List<String> surahs;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    surahs = QuranLibrary().getAllSurahs(isArabic: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppPadding.medium),
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 100),
            itemCount: surahs.length,
            itemBuilder: (context, index) {
              final surahName = surahs[index];
              final surahNumber = index + 1;

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppPadding.medium),
                  ),
                  shadowColor: Colors.black26,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppPadding.medium),
                    onTap: () async {
                      final url = quran.getAudioURLBySurah(surahNumber);

                      widget.onSelectNew(
                        EpisodeModel(
                          uuid: "quran_$surahNumber",
                          title: surahName,
                          description: "Surah $surahName",
                          audioUrl: url,
                          imageUrl:
                              "https://cloud.fayezsoft.com/api/v1/file/get/569a9b3a-231a-4523-9366-417277685a42.png", // Placeholder or relevant image
                        ),
                        Duration.zero,
                        [],
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: 20,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppPadding.medium),

                        color: Colors.white,
                        border: Border.all(color: AppColors.primary2, width: 1),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: AppColors.primary2,
                            child: Text(
                              surahNumber.toString(),
                              style: AppTextStyles.font16White.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              surahName,
                              style: AppTextStyles.font16White.copyWith(
                                color: AppColors.primary2,
                              ),
                            ),
                          ),
                          const Icon(Icons.play_arrow, color: Colors.white),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
