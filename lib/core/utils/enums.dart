import 'package:liste/core/utils/app_texts.dart';

// `Genre` names match remote API identifiers (Taddy PODCASTSERIES_*).
// ignore_for_file: constant_identifier_names

enum UserType { listener, talker, writer }

bool isCreatorUserType(String? type) =>
    type == UserType.talker.name || type == UserType.writer.name;

enum ContentType { audio, video, youtube, rss , podcast}

enum ListeningCategory {
  science,
  education,
  news,
  health,
  business,
  arts,
  music,
  podcasts,
  spirituality,
  languageLearning,
  selfImprovement,
  sports,
  comedy,
  fiction,
  government,
  history,
  societyAndCulture,
  technology,
  trueCrime,
  tvAndFilm,
}

extension ListeningCategoryExtension on ListeningCategory {
  String get displayName {
    switch (this) {
      case ListeningCategory.science:
        return AppTexts.genreScience;
      case ListeningCategory.education:
        return AppTexts.genreEducation;
      case ListeningCategory.news:
        return AppTexts.genreNews;
      case ListeningCategory.health:
        return AppTexts.genreHealthFitness;
      case ListeningCategory.business:
        return AppTexts.genreBusiness;
      case ListeningCategory.arts:
        return AppTexts.genreArts;
      case ListeningCategory.music:
        return AppTexts.genreMusic;
      case ListeningCategory.podcasts:
        return AppTexts.podcasts;
      case ListeningCategory.spirituality:
        return AppTexts.genreSpiritualityReligion;
      case ListeningCategory.languageLearning:
        return AppTexts.genreLanguageLearning;
      case ListeningCategory.selfImprovement:
        return AppTexts.genreSelfImprovement;
      case ListeningCategory.sports:
        return AppTexts.genreSports;
      case ListeningCategory.comedy:
        return AppTexts.genreComedy;
      case ListeningCategory.fiction:
        return AppTexts.genreFiction;
      case ListeningCategory.government:
        return AppTexts.genreGovernment;
      case ListeningCategory.history:
        return AppTexts.genreHistory;
      case ListeningCategory.societyAndCulture:
        return AppTexts.genreSocietyCulture;
      case ListeningCategory.technology:
        return AppTexts.genreTechnology;
      case ListeningCategory.trueCrime:
        return AppTexts.genreTrueCrime;
      case ListeningCategory.tvAndFilm:
        return AppTexts.genreTvFilm;
    }
  }

  /// Arabic label for the category, independent of the active app locale.
  /// Used for keyword chips that must always render in Arabic.
  String get arabicName {
    switch (this) {
      case ListeningCategory.science:
        return 'العلوم';
      case ListeningCategory.education:
        return 'التعليم';
      case ListeningCategory.news:
        return 'الأخبار';
      case ListeningCategory.health:
        return 'الصحة واللياقة';
      case ListeningCategory.business:
        return 'الأعمال';
      case ListeningCategory.arts:
        return 'الفنون';
      case ListeningCategory.music:
        return 'الموسيقى';
      case ListeningCategory.podcasts:
        return 'بودكاست';
      case ListeningCategory.spirituality:
        return 'الروحانية والديانة';
      case ListeningCategory.languageLearning:
        return 'تعلم اللغات';
      case ListeningCategory.selfImprovement:
        return 'تطوير الذات';
      case ListeningCategory.sports:
        return 'الرياضة';
      case ListeningCategory.comedy:
        return 'الكوميديا';
      case ListeningCategory.fiction:
        return 'الخيال';
      case ListeningCategory.government:
        return 'الحكومة';
      case ListeningCategory.history:
        return 'التاريخ';
      case ListeningCategory.societyAndCulture:
        return 'المجتمع والثقافة';
      case ListeningCategory.technology:
        return 'التكنولوجيا';
      case ListeningCategory.trueCrime:
        return 'الجرائم الواقعية';
      case ListeningCategory.tvAndFilm:
        return 'التلفزيون والسينما';
    }
  }

  String get description {
    switch (this) {
      case ListeningCategory.science:
        return AppTexts.descScience;
      case ListeningCategory.education:
        return AppTexts.descEducation;
      case ListeningCategory.news:
        return AppTexts.descNews;
      case ListeningCategory.health:
        return AppTexts.descHealth;
      case ListeningCategory.business:
        return AppTexts.descBusiness;
      case ListeningCategory.arts:
        return AppTexts.descArts;
      case ListeningCategory.music:
        return AppTexts.descMusic;
      case ListeningCategory.podcasts:
        return AppTexts.descPodcasts;
      case ListeningCategory.spirituality:
        return AppTexts.descSpirituality;
      case ListeningCategory.languageLearning:
        return AppTexts.descLanguageLearning;
      case ListeningCategory.selfImprovement:
        return AppTexts.descSelfImprovement;
      case ListeningCategory.sports:
        return AppTexts.descSports;
      case ListeningCategory.comedy:
        return AppTexts.descComedy;
      case ListeningCategory.fiction:
        return AppTexts.descFiction;
      case ListeningCategory.government:
        return AppTexts.descGovernment;
      case ListeningCategory.history:
        return AppTexts.descHistory;
      case ListeningCategory.societyAndCulture:
        return AppTexts.descSocietyCulture;
      case ListeningCategory.technology:
        return AppTexts.descTechnology;
      case ListeningCategory.trueCrime:
        return AppTexts.descTrueCrime;
      case ListeningCategory.tvAndFilm:
        return AppTexts.descTvFilm;
    }
  }
}

extension GenreExtension on Genre {
  String get displayName {
    switch (this) {
      case Genre.PODCASTSERIES_ARTS:
        return AppTexts.genreArts;
      case Genre.PODCASTSERIES_BUSINESS:
        return AppTexts.genreBusiness;
      case Genre.PODCASTSERIES_BUSINESS_CAREERS:
        return AppTexts.genreBusinessCareers;
      case Genre.PODCASTSERIES_BUSINESS_ENTREPRENEURSHIP:
        return AppTexts.genreBusinessEntrepreneurship;
      case Genre.PODCASTSERIES_BUSINESS_INVESTING:
        return AppTexts.genreBusinessInvesting;
      case Genre.PODCASTSERIES_BUSINESS_MANAGEMENT:
        return AppTexts.genreBusinessManagement;
      case Genre.PODCASTSERIES_BUSINESS_MARKETING:
        return AppTexts.genreBusinessMarketing;
      case Genre.PODCASTSERIES_BUSINESS_NON_PROFIT:
        return AppTexts.genreBusinessNonProfit;
      case Genre.PODCASTSERIES_COMEDY:
        return AppTexts.genreComedy;
      case Genre.PODCASTSERIES_EDUCATION:
        return AppTexts.genreEducation;
      case Genre.PODCASTSERIES_EDUCATION_LANGUAGE_LEARNING:
        return AppTexts.genreLanguageLearning;
      case Genre.PODCASTSERIES_EDUCATION_SELF_IMPROVEMENT:
        return AppTexts.genreSelfImprovement;
      case Genre.PODCASTSERIES_FICTION:
        return AppTexts.genreFiction;
      case Genre.PODCASTSERIES_GOVERNMENT:
        return AppTexts.genreGovernment;
      case Genre.PODCASTSERIES_HEALTH_AND_FITNESS:
        return AppTexts.genreHealthFitness;
      case Genre.PODCASTSERIES_HISTORY:
        return AppTexts.genreHistory;
      case Genre.PODCASTSERIES_MUSIC:
        return AppTexts.genreMusic;
      case Genre.PODCASTSERIES_NEWS:
        return AppTexts.genreNews;
      case Genre.PODCASTSERIES_NEWS_BUSINESS:
        return AppTexts.genreNewsBusiness;
      case Genre.PODCASTSERIES_RELIGION_AND_SPIRITUALITY:
        return AppTexts.genreSpiritualityReligion;
      case Genre.PODCASTSERIES_SCIENCE:
        return AppTexts.genreScience;
      case Genre.PODCASTSERIES_SOCIETY_AND_CULTURE:
        return AppTexts.genreSocietyCulture;
      case Genre.PODCASTSERIES_SPORTS:
        return AppTexts.genreSports;
      case Genre.PODCASTSERIES_TECHNOLOGY:
        return AppTexts.genreTechnology;
      case Genre.PODCASTSERIES_TRUE_CRIME:
        return AppTexts.genreTrueCrime;
      case Genre.PODCASTSERIES_TV_AND_FILM:
        return AppTexts.genreTvFilm;
    }
  }
}

extension ListeningCategoryToGenre on ListeningCategory {
  List<Genre> get genres {
    switch (this) {
      case ListeningCategory.science:
        return [Genre.PODCASTSERIES_SCIENCE, Genre.PODCASTSERIES_TECHNOLOGY];
      case ListeningCategory.education:
        return [Genre.PODCASTSERIES_EDUCATION, Genre.PODCASTSERIES_HISTORY];
      case ListeningCategory.news:
        return [Genre.PODCASTSERIES_NEWS, Genre.PODCASTSERIES_NEWS_BUSINESS];
      case ListeningCategory.health:
        return [Genre.PODCASTSERIES_HEALTH_AND_FITNESS];
      case ListeningCategory.business:
        return [
          Genre.PODCASTSERIES_BUSINESS,
          Genre.PODCASTSERIES_BUSINESS_CAREERS,
          Genre.PODCASTSERIES_BUSINESS_ENTREPRENEURSHIP,
          Genre.PODCASTSERIES_BUSINESS_INVESTING,
          Genre.PODCASTSERIES_BUSINESS_MANAGEMENT,
          Genre.PODCASTSERIES_BUSINESS_MARKETING,
          Genre.PODCASTSERIES_BUSINESS_NON_PROFIT,
        ];
      case ListeningCategory.arts:
        return [
          Genre.PODCASTSERIES_ARTS,
          Genre.PODCASTSERIES_SOCIETY_AND_CULTURE,
        ];
      case ListeningCategory.music:
        return [Genre.PODCASTSERIES_MUSIC];
      case ListeningCategory.podcasts:
        return [
          Genre.PODCASTSERIES_COMEDY,
          Genre.PODCASTSERIES_FICTION,
          Genre.PODCASTSERIES_TRUE_CRIME,
          Genre.PODCASTSERIES_TV_AND_FILM,
        ];
      case ListeningCategory.spirituality:
        return [Genre.PODCASTSERIES_RELIGION_AND_SPIRITUALITY];
      case ListeningCategory.languageLearning:
        return [Genre.PODCASTSERIES_EDUCATION_LANGUAGE_LEARNING];
      case ListeningCategory.selfImprovement:
        return [Genre.PODCASTSERIES_EDUCATION_SELF_IMPROVEMENT];
      case ListeningCategory.sports:
        return [Genre.PODCASTSERIES_SPORTS];
      case ListeningCategory.comedy:
        return [Genre.PODCASTSERIES_COMEDY];
      case ListeningCategory.fiction:
        return [Genre.PODCASTSERIES_FICTION];
      case ListeningCategory.government:
        return [Genre.PODCASTSERIES_GOVERNMENT];
      case ListeningCategory.history:
        return [Genre.PODCASTSERIES_HISTORY];
      case ListeningCategory.societyAndCulture:
        return [Genre.PODCASTSERIES_SOCIETY_AND_CULTURE];
      case ListeningCategory.technology:
        return [Genre.PODCASTSERIES_TECHNOLOGY];
      case ListeningCategory.trueCrime:
        return [Genre.PODCASTSERIES_TRUE_CRIME];
      case ListeningCategory.tvAndFilm:
        return [Genre.PODCASTSERIES_TV_AND_FILM];
    }
  }
}

extension ListeningCategoryX on ListeningCategory {
  bool isSelected(List<String> selected) {
    return selected.contains(name);
  }
}

enum Genre {
  PODCASTSERIES_ARTS,
  PODCASTSERIES_BUSINESS,
  PODCASTSERIES_BUSINESS_CAREERS,
  PODCASTSERIES_BUSINESS_ENTREPRENEURSHIP,
  PODCASTSERIES_BUSINESS_INVESTING,
  PODCASTSERIES_BUSINESS_MANAGEMENT,
  PODCASTSERIES_BUSINESS_MARKETING,
  PODCASTSERIES_BUSINESS_NON_PROFIT,
  PODCASTSERIES_COMEDY,
  PODCASTSERIES_EDUCATION,
  PODCASTSERIES_EDUCATION_LANGUAGE_LEARNING,
  PODCASTSERIES_EDUCATION_SELF_IMPROVEMENT,
  PODCASTSERIES_FICTION,
  PODCASTSERIES_GOVERNMENT,
  PODCASTSERIES_HEALTH_AND_FITNESS,
  PODCASTSERIES_HISTORY,
  PODCASTSERIES_MUSIC,
  PODCASTSERIES_NEWS,
  PODCASTSERIES_NEWS_BUSINESS,
  PODCASTSERIES_RELIGION_AND_SPIRITUALITY,
  PODCASTSERIES_SCIENCE,
  PODCASTSERIES_SOCIETY_AND_CULTURE,
  PODCASTSERIES_SPORTS,
  PODCASTSERIES_TECHNOLOGY,
  PODCASTSERIES_TRUE_CRIME,
  PODCASTSERIES_TV_AND_FILM,
}

enum GoalType {
  daily,
  weekly,
  monthly,
  yearly,
}

enum Mood {
  happy,
  sad,
  relaxed,
  stressed,
  bored,
}
