import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';

class QuranReciter {
  const QuranReciter({
    required this.id,
    required this.server,
    required this.nameEn,
    required this.nameAr,
    this.requiresPremium = false,
  });

  final String id;
  final String server;
  final String nameEn;
  final String nameAr;
  final bool requiresPremium;

  String nameFor(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    return lang == 'ar' ? nameAr : nameEn;
  }

  bool isLockedFor(bool isPremium) => requiresPremium && !isPremium;
}

const List<QuranReciter> quranReciters = [
  QuranReciter(
    id: 'alafasy',
    server: 'https://server8.mp3quran.net/afs/',
    nameEn: 'Mishary Alafasy',
    nameAr: 'مشاري العفاسي',
  ),
  QuranReciter(
    id: 'husary',
    server: 'https://server13.mp3quran.net/husr/',
    nameEn: 'Mahmoud Al-Husary',
    nameAr: 'محمود خليل الحصري',
  ),
  QuranReciter(
    id: 'abdulbasit',
    server: 'https://server7.mp3quran.net/basit/',
    nameEn: 'Abdul Basit',
    nameAr: 'عبد الباسط عبد الصمد',
  ),
  QuranReciter(
    id: 'minshawi',
    server: 'https://server10.mp3quran.net/minsh/',
    nameEn: 'Al-Minshawi',
    nameAr: 'محمد صديق المنشاوي',
    requiresPremium: true,
  ),
  QuranReciter(
    id: 'sudais',
    server: 'https://server11.mp3quran.net/sds/',
    nameEn: 'Abdurrahman As-Sudais',
    nameAr: 'عبد الرحمن السديس',
    requiresPremium: true,
  ),
  QuranReciter(
    id: 'maher',
    server: 'https://server12.mp3quran.net/maher/',
    nameEn: 'Maher Al Muaiqly',
    nameAr: 'ماهر المعيقلي',
    requiresPremium: true,
  ),
  QuranReciter(
    id: 'yasser',
    server: 'https://server11.mp3quran.net/yasser/',
    nameEn: 'Yasser Al-Dosari',
    nameAr: 'ياسر الدوسري',
    requiresPremium: true,
  ),
  QuranReciter(
    id: 'fares',
    server: 'https://server8.mp3quran.net/frs_a/',
    nameEn: 'Fares Abbad',
    nameAr: 'فارس عباد',
    requiresPremium: true,
  ),
  QuranReciter(
    id: 'ajmy',
    server: 'https://server10.mp3quran.net/ajm/',
    nameEn: 'Ahmad Al-Ajmy',
    nameAr: 'أحمد العجمي',
    requiresPremium: true,
  ),
  QuranReciter(
    id: 'qatami',
    server: 'https://server6.mp3quran.net/qtm/',
    nameEn: 'Nasser Al-Qatami',
    nameAr: 'ناصر القطامي',
    requiresPremium: true,
  ),
  QuranReciter(
    id: 'hudhaify',
    server: 'https://server9.mp3quran.net/hthfi/',
    nameEn: 'Ali Al-Hudhaify',
    nameAr: 'علي الحذيفي',
    requiresPremium: true,
  ),
  QuranReciter(
    id: 'ayyoub',
    server: 'https://server8.mp3quran.net/ayyub/',
    nameEn: 'Muhammad Ayyub',
    nameAr: 'محمد أيوب',
    requiresPremium: true,
  ),
  QuranReciter(
    id: 'ghamadi',
    server: 'https://server7.mp3quran.net/s_gmd/',
    nameEn: 'Saad Al-Ghamdi',
    nameAr: 'سعد الغامدي',
    requiresPremium: true,
  ),
  QuranReciter(
    id: 'shuraym',
    server: 'https://server7.mp3quran.net/shur/',
    nameEn: 'Saud Al-Shuraim',
    nameAr: 'سعود الشريم',
    requiresPremium: true,
  ),
  QuranReciter(
    id: 'jibreel',
    server: 'https://server8.mp3quran.net/jbrl/',
    nameEn: 'Muhammad Jibreel',
    nameAr: 'محمد جبريل',
    requiresPremium: true,
  ),
  QuranReciter(
    id: 'ali_jaber',
    server: 'https://server11.mp3quran.net/a_jbr/',
    nameEn: 'Ali Jaber',
    nameAr: 'علي جابر',
    requiresPremium: true,
  ),
  QuranReciter(
    id: 'budair',
    server: 'https://server6.mp3quran.net/s_bud/',
    nameEn: 'Salah Al-Budair',
    nameAr: 'صلاح البدير',
    requiresPremium: true,
  ),
  QuranReciter(
    id: 'akhdar',
    server: 'https://server6.mp3quran.net/akdr/',
    nameEn: 'Ibrahim Al-Akhdar',
    nameAr: 'إبراهيم الأخضر',
    requiresPremium: true,
  ),
  QuranReciter(
    id: 'tunaiji',
    server: 'https://server12.mp3quran.net/tnjy/',
    nameEn: 'Khalifa Al-Tunaiji',
    nameAr: 'خليفة الطنيجي',
    requiresPremium: true,
  ),
];

final QuranReciter kDefaultQuranReciter = quranReciters[0];

QuranReciter quranReciterById(String id) {
  for (final reciter in quranReciters) {
    if (reciter.id == id) return reciter;
  }
  return kDefaultQuranReciter;
}

class QuranReciterStore {
  QuranReciterStore._();
  static const _key = 'quran_selected_reciter';
  static String _id = kDefaultQuranReciter.id;

  static QuranReciter get selected => quranReciterById(_id);

  static QuranReciter accessible({required bool isPremium}) {
    final reciter = selected;
    if (reciter.isLockedFor(isPremium)) return kDefaultQuranReciter;
    return reciter;
  }

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _id = prefs.getString(_key) ?? kDefaultQuranReciter.id;
  }

  static Future<void> setReciter(QuranReciter reciter) async {
    _id = reciter.id;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, reciter.id);
  }
}

int? quranSurahNumber(EpisodeModel episode) {
  final uuid = episode.uuid.trim();
  if (!uuid.startsWith('quran')) return null;
  final rest = uuid.startsWith('quran_') ? uuid.substring(6) : uuid.substring(5);
  return int.tryParse(rest.split('_').last);
}

QuranReciter reciterForEpisode(EpisodeModel episode) {
  final uuid = episode.uuid.trim();
  if (uuid.startsWith('quran_')) {
    final rest = uuid.substring(6);
    final split = rest.lastIndexOf('_');
    if (split > 0) {
      return quranReciterById(rest.substring(0, split));
    }
  }
  return QuranReciterStore.selected;
}

EpisodeModel accessibleQuranEpisode(
  EpisodeModel episode, {
  required bool isPremium,
}) {
  if (!isQuranEpisode(episode)) return episode;
  final reciter = reciterForEpisode(episode);
  if (!reciter.isLockedFor(isPremium)) return episode;
  final surah = quranSurahNumber(episode) ?? 1;
  return episodeForSurah(surah, reciter: kDefaultQuranReciter);
}

String quranAudioUrl(int surahNumber, QuranReciter reciter) {
  final n = surahNumber.toString().padLeft(3, '0');
  return '${reciter.server}$n.mp3';
}

String quranEveryayahFolder(String reciterId) {
  switch (reciterId) {
    case 'husary':
      return 'Husary_128kbps';
    case 'abdulbasit':
      return 'Abdul_Basit_Murattal_128kbps';
    case 'minshawi':
      return 'Minshawy_Murattal_128kbps';
    case 'sudais':
      return 'Sudais_128kbps';
    case 'maher':
      return 'MaherAlMuaiqly128kbps';
    case 'yasser':
      return 'Yasser_Ad-Dussary_128kbps';
    default:
      return 'Alafasy_128kbps';
  }
}

String quranAyahAudioUrl(int surahNumber, int ayah, QuranReciter reciter) {
  final folder = quranEveryayahFolder(reciter.id);
  final s = surahNumber.toString().padLeft(3, '0');
  final a = ayah.toString().padLeft(3, '0');
  return 'https://everyayah.com/data/$folder/$s$a.mp3';
}

EpisodeModel episodeForSurah(int surahNumber, {QuranReciter? reciter}) {
  final chosen = reciter ?? QuranReciterStore.selected;
  final surahNameAr = quran.getSurahNameArabic(surahNumber);
  final surahNameEn = quran.getSurahName(surahNumber);
  final versesCount = quran.getVerseCount(surahNumber);

  return EpisodeModel(
    uuid: 'quran_${chosen.id}_$surahNumber',
    title: surahNameAr,
    description: AppTexts.surahDescription(surahNameEn, '$versesCount'),
    mediaUrl: quranAudioUrl(surahNumber, chosen),
    imageUrl: '',
    source: 'Quran',
    userId: 'quran_${chosen.id}',
  );
}

List<EpisodeModel> allQuranSurahEpisodes({QuranReciter? reciter}) {
  final chosen = reciter ?? QuranReciterStore.selected;
  return List<EpisodeModel>.generate(
    114,
    (index) => episodeForSurah(index + 1, reciter: chosen),
  );
}

List<EpisodeModel> quranQueueFor(EpisodeModel selected) {
  if (!isQuranEpisode(selected)) return const [];
  return allQuranSurahEpisodes(reciter: reciterForEpisode(selected));
}

class DailyQuranPick {
  const DailyQuranPick({required this.surah, required this.reciter});

  final int surah;
  final QuranReciter reciter;

  EpisodeModel get episode => episodeForSurah(surah, reciter: reciter);

  List<EpisodeModel> get queue => allQuranSurahEpisodes(reciter: reciter);

  String subtitle(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final surahName = isAr
        ? quran.getSurahNameArabic(surah)
        : quran.getSurahName(surah);
    return '$surahName · ${reciter.nameFor(context)}';
  }
}

DailyQuranPick dailyQuranPick({
  required bool isPremium,
  DateTime? now,
}) {
  final date = now ?? DateTime.now();
  final day = DateTime(date.year, date.month, date.day)
      .difference(DateTime(date.year))
      .inDays;
  final reciters = quranReciters
      .where((reciter) => !reciter.isLockedFor(isPremium))
      .toList();
  final reciter = reciters.isEmpty
      ? kDefaultQuranReciter
      : reciters[day % reciters.length];
  return DailyQuranPick(
    surah: (day % 114) + 1,
    reciter: reciter,
  );
}

Future<void> playDailyQuran({
  required bool isPremium,
  required void Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  ) onPlay,
}) async {
  await QuranReciterStore.load();
  final pick = dailyQuranPick(isPremium: isPremium);
  onPlay(pick.episode, Duration.zero, pick.queue);
}
