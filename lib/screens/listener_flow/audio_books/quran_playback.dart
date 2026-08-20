import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:quran/quran.dart' as quran;

int? quranSurahNumber(EpisodeModel episode) {
  final uuid = episode.uuid.trim();
  if (uuid.startsWith('quran_')) {
    return int.tryParse(uuid.substring(6));
  }
  if (uuid.startsWith('quran')) {
    return int.tryParse(uuid.replaceFirst('quran', ''));
  }
  return null;
}

EpisodeModel episodeForSurah(int surahNumber) {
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

List<EpisodeModel> allQuranSurahEpisodes() {
  return List<EpisodeModel>.generate(114, (index) => episodeForSurah(index + 1));
}

List<EpisodeModel> quranQueueFor(EpisodeModel selected) {
  if (!isQuranEpisode(selected)) return const [];
  return allQuranSurahEpisodes();
}
