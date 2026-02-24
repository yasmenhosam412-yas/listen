enum UserType { listener, talker }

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
      case ListeningCategory.languageLearning:
        return "Language Learning";
      case ListeningCategory.selfImprovement:
        return "Self Improvement";
      case ListeningCategory.societyAndCulture:
        return "Society & Culture";
      case ListeningCategory.trueCrime:
        return "True Crime";
      case ListeningCategory.tvAndFilm:
        return "TV & Film";
      default:
        return name[0].toUpperCase() +
            name.substring(1);
    }
  }

  String get description {
    switch (this) {
      case ListeningCategory.science:
        return "Science & Technology – Discoveries, space, AI, medicine, innovation";
      case ListeningCategory.education:
        return "Education & Lectures – Academic talks, history lessons, learning resources";
      case ListeningCategory.news:
        return "News & Current Affairs – Politics, economy, world events";
      case ListeningCategory.health:
        return "Health & Wellness – Fitness, nutrition, psychology, mindfulness";
      case ListeningCategory.business:
        return "Business & Finance – Entrepreneurship, investing, marketing";
      case ListeningCategory.arts:
        return "Arts & Culture – Literature, philosophy, theater, visual arts";
      case ListeningCategory.music:
        return "Music & Entertainment – Albums, artist interviews, music history";
      case ListeningCategory.podcasts:
        return "Podcasts & Storytelling – Fiction, documentaries, comedy, true crime";
      case ListeningCategory.spirituality:
        return "Spirituality & Religion – Teachings, meditation, faith discussions";
      case ListeningCategory.languageLearning:
        return "Language Learning – Lessons, practice conversations, vocabulary";
      case ListeningCategory.selfImprovement:
        return "Motivation & Self-Improvement – Productivity, life skills, inspiration";
      case ListeningCategory.sports:
        return "Sports & Recreation – Commentary, analysis, athlete interviews";
      case ListeningCategory.comedy:
        return "Comedy – Stand-up, sketches, humorous discussions";
      case ListeningCategory.fiction:
        return "Fiction – Storytelling, novels, dramatized podcasts";
      case ListeningCategory.government:
        return "Government & Politics – Public policy, administration, civic affairs";
      case ListeningCategory.history:
        return "History – Events, biographies, cultural evolution";
      case ListeningCategory.societyAndCulture:
        return "Society & Culture – Social issues, human stories, anthropology";
      case ListeningCategory.technology:
        return "Technology – Innovation, gadgets, coding, AI";
      case ListeningCategory.trueCrime:
        return "True Crime – Investigations, cases, crime stories";
      case ListeningCategory.tvAndFilm:
        return "TV & Film – Reviews, interviews, cinematic discussions";
    }
  }
}


extension GenreExtension on Genre {
  String get displayName {
    switch (this) {
      case Genre.PODCASTSERIES_ARTS:
        return "Arts";
      case Genre.PODCASTSERIES_BUSINESS:
        return "Business";
      case Genre.PODCASTSERIES_BUSINESS_CAREERS:
        return "Business - Careers";
      case Genre.PODCASTSERIES_BUSINESS_ENTREPRENEURSHIP:
        return "Business - Entrepreneurship";
      case Genre.PODCASTSERIES_BUSINESS_INVESTING:
        return "Business - Investing";
      case Genre.PODCASTSERIES_BUSINESS_MANAGEMENT:
        return "Business - Management";
      case Genre.PODCASTSERIES_BUSINESS_MARKETING:
        return "Business - Marketing";
      case Genre.PODCASTSERIES_BUSINESS_NON_PROFIT:
        return "Business - Non-Profit";
      case Genre.PODCASTSERIES_COMEDY:
        return "Comedy";
      case Genre.PODCASTSERIES_EDUCATION:
        return "Education";
      case Genre.PODCASTSERIES_EDUCATION_LANGUAGE_LEARNING:
        return "Language Learning";
      case Genre.PODCASTSERIES_EDUCATION_SELF_IMPROVEMENT:
        return "Self Improvement";
      case Genre.PODCASTSERIES_FICTION:
        return "Fiction";
      case Genre.PODCASTSERIES_GOVERNMENT:
        return "Government";
      case Genre.PODCASTSERIES_HEALTH_AND_FITNESS:
        return "Health & Fitness";
      case Genre.PODCASTSERIES_HISTORY:
        return "History";
      case Genre.PODCASTSERIES_MUSIC:
        return "Music";
      case Genre.PODCASTSERIES_NEWS:
        return "News";
      case Genre.PODCASTSERIES_NEWS_BUSINESS:
        return "News & Business";
      case Genre.PODCASTSERIES_RELIGION_AND_SPIRITUALITY:
        return "Spirituality & Religion";
      case Genre.PODCASTSERIES_SCIENCE:
        return "Science";
      case Genre.PODCASTSERIES_SOCIETY_AND_CULTURE:
        return "Society & Culture";
      case Genre.PODCASTSERIES_SPORTS:
        return "Sports";
      case Genre.PODCASTSERIES_TECHNOLOGY:
        return "Technology";
      case Genre.PODCASTSERIES_TRUE_CRIME:
        return "True Crime";
      case Genre.PODCASTSERIES_TV_AND_FILM:
        return "TV & Film";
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
