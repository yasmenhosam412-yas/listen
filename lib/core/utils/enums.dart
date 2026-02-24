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
      case Genre.podcastSeriesArts:
        return "Arts";
      case Genre.podcastSeriesBusiness:
        return "Business";
      case Genre.podcastSeriesBusinessCareers:
        return "Business - Careers";
      case Genre.podcastSeriesBusinessEntrepreneurship:
        return "Business - Entrepreneurship";
      case Genre.podcastSeriesBusinessInvesting:
        return "Business - Investing";
      case Genre.podcastSeriesBusinessManagement:
        return "Business - Management";
      case Genre.podcastSeriesBusinessMarketing:
        return "Business - Marketing";
      case Genre.podcastSeriesBusinessNonProfit:
        return "Business - Non-Profit";
      case Genre.podcastSeriesComedy:
        return "Comedy";
      case Genre.podcastSeriesEducation:
        return "Education";
      case Genre.podcastSeriesEducationLanguageLearning:
        return "Language Learning";
      case Genre.podcastSeriesEducationSelfImprovement:
        return "Self Improvement";
      case Genre.podcastSeriesFiction:
        return "Fiction";
      case Genre.podcastSeriesGovernment:
        return "Government";
      case Genre.podcastSeriesHealthAndFitness:
        return "Health & Fitness";
      case Genre.podcastSeriesHistory:
        return "History";
      case Genre.podcastSeriesMusic:
        return "Music";
      case Genre.podcastSeriesNews:
        return "News";
      case Genre.podcastSeriesNewsBusiness:
        return "News & Business";
      case Genre.podcastSeriesReligionAndSpirituality:
        return "Spirituality & Religion";
      case Genre.podcastSeriesScience:
        return "Science";
      case Genre.podcastSeriesSocietyAndCulture:
        return "Society & Culture";
      case Genre.podcastSeriesSports:
        return "Sports";
      case Genre.podcastSeriesTechnology:
        return "Technology";
      case Genre.podcastSeriesTrueCrime:
        return "True Crime";
      case Genre.podcastSeriesTvAndFilm:
        return "TV & Film";
    }
  }
}


extension ListeningCategoryToGenre on ListeningCategory {
  List<Genre> get genres {
    switch (this) {
      case ListeningCategory.science:
        return [Genre.podcastSeriesScience, Genre.podcastSeriesTechnology];
      case ListeningCategory.education:
        return [Genre.podcastSeriesEducation, Genre.podcastSeriesHistory];
      case ListeningCategory.news:
        return [Genre.podcastSeriesNews, Genre.podcastSeriesNewsBusiness];
      case ListeningCategory.health:
        return [Genre.podcastSeriesHealthAndFitness];
      case ListeningCategory.business:
        return [
          Genre.podcastSeriesBusiness,
          Genre.podcastSeriesBusinessCareers,
          Genre.podcastSeriesBusinessEntrepreneurship,
          Genre.podcastSeriesBusinessInvesting,
          Genre.podcastSeriesBusinessManagement,
          Genre.podcastSeriesBusinessMarketing,
          Genre.podcastSeriesBusinessNonProfit,
        ];
      case ListeningCategory.arts:
        return [
          Genre.podcastSeriesArts,
          Genre.podcastSeriesSocietyAndCulture,
        ];
      case ListeningCategory.music:
        return [Genre.podcastSeriesMusic];
      case ListeningCategory.podcasts:
        return [
          Genre.podcastSeriesComedy,
          Genre.podcastSeriesFiction,
          Genre.podcastSeriesTrueCrime,
          Genre.podcastSeriesTvAndFilm,
        ];
      case ListeningCategory.spirituality:
        return [Genre.podcastSeriesReligionAndSpirituality];
      case ListeningCategory.languageLearning:
        return [Genre.podcastSeriesEducationLanguageLearning];
      case ListeningCategory.selfImprovement:
        return [Genre.podcastSeriesEducationSelfImprovement];
      case ListeningCategory.sports:
        return [Genre.podcastSeriesSports];
      case ListeningCategory.comedy:
        return [Genre.podcastSeriesComedy];
      case ListeningCategory.fiction:
        return [Genre.podcastSeriesFiction];
      case ListeningCategory.government:
        return [Genre.podcastSeriesGovernment];
      case ListeningCategory.history:
        return [Genre.podcastSeriesHistory];
      case ListeningCategory.societyAndCulture:
        return [Genre.podcastSeriesSocietyAndCulture];
      case ListeningCategory.technology:
        return [Genre.podcastSeriesTechnology];
      case ListeningCategory.trueCrime:
        return [Genre.podcastSeriesTrueCrime];
      case ListeningCategory.tvAndFilm:
        return [Genre.podcastSeriesTvAndFilm];
    }
  }


}


extension ListeningCategoryX on ListeningCategory {
  bool isSelected(List<String> selected) {
    return selected.contains(name);
  }
}


enum Genre {
  podcastSeriesArts,
  podcastSeriesBusiness,
  podcastSeriesBusinessCareers,
  podcastSeriesBusinessEntrepreneurship,
  podcastSeriesBusinessInvesting,
  podcastSeriesBusinessManagement,
  podcastSeriesBusinessMarketing,
  podcastSeriesBusinessNonProfit,
  podcastSeriesComedy,
  podcastSeriesEducation,
  podcastSeriesEducationLanguageLearning,
  podcastSeriesEducationSelfImprovement,
  podcastSeriesFiction,
  podcastSeriesGovernment,
  podcastSeriesHealthAndFitness,
  podcastSeriesHistory,
  podcastSeriesMusic,
  podcastSeriesNews,
  podcastSeriesNewsBusiness,
  podcastSeriesReligionAndSpirituality,
  podcastSeriesScience,
  podcastSeriesSocietyAndCulture,
  podcastSeriesSports,
  podcastSeriesTechnology,
  podcastSeriesTrueCrime,
  podcastSeriesTvAndFilm,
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
