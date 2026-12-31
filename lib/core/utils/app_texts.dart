import 'package:easy_localization/easy_localization.dart';

class AppTexts {
  static String get appName => "app_name".tr();

  static String get appNameShort => "app_name_short".tr();

  static String get appNameStudio => "app_name_studio".tr();

  static String get welcomeMessage => "welcome_message".tr();

  static String get login => "login".tr();

  static String get loginWithGoogle => "login_with_google".tr();

  static String get loginWithApple => "login_with_apple".tr();

  static String get orContinueWith => "or_continue_with".tr();

  static String get enterCredentials => "enterCredentials".tr();

  static String get enterYourEmail => 'enterYourEmail'.tr();

  static String get enterYourPass => 'enterYourPass'.tr();

  static String get forgetPass => 'forget_pass'.tr();

  static String get noAccount => 'no_account'.tr();

  static String get signup => 'signup'.tr();

  static String get validatorEmailRequired => 'validator_email_required'.tr();

  static String get validatorEmailInvalid => 'validator_email_invalid'.tr();

  static String get validatorPassRequired => 'validator_pass_required'.tr();

  static String get validatorPassInvalid => 'validator_pass_invalid'.tr();

  static String get onboarding => 'onboarding'.tr();

  static String get discoverPodcasts => 'DiscoverPodcasts'.tr();

  static String get onboarding2 => 'onboarding2'.tr();

  static String get discoverPodcasts2 => 'DiscoverPodcasts2'.tr();

  static String get onboarding3 => 'onboarding3'.tr();

  static String get discoverPodcasts3 => 'DiscoverPodcasts3'.tr();

  static String get next => 'next'.tr();

  static String get getStarted => 'getStarted'.tr();

  static String get skip => 'skip'.tr();

  static String get welcomeSignup => 'welcome_signup'.tr();

  static String get enterYourUserName => 'enterYourUserName'.tr();

  static String get validatorNameRequired => 'validator_name_required'.tr();

  static String get validatorNameInvalid => 'validator_name_invalid'.tr();

  static String get enterYourConfirmPass => 'enterYourConfirmPass'.tr();

  static String get haveAccountAlready => 'haveAccountAlready'.tr();

  static String get signupExitTitle => 'signup_exit_title'.tr();

  static String get signupExitMessage => 'signup_exit_message'.tr();

  static String get signupStay => 'signup_stay'.tr();

  static String get signupExitToLogin => 'signup_exit_to_login'.tr();

  static String get chooseRoleCategories => 'choose_role_categories'.tr();

  static String get setUsernameProfileImage =>
      'set_username_profile_image'.tr();

  static String get passwordsDoNotMatch => 'passwords_do_not_match'.tr();

  static String get selectPreferences => 'select_preferences'.tr();

  static String get finalizeProfile => 'finalize_profile'.tr();

  static String get finish => 'finish'.tr();

  static String get selectRole => 'select_role'.tr();

  static String get roleMismatchListener => 'role_mismatch_listener'.tr();

  static String get roleMismatchTalker => 'role_mismatch_talker'.tr();

  static String get roleMismatchWriter => 'role_mismatch_writer'.tr();

  static String get roleListener => 'role_listener'.tr();

  static String get roleTalker => 'role_talker'.tr();

  static String get roleWriter => 'role_writer'.tr();

  static String get selectCat => 'select_cat'.tr();

  static String get resetPasswordMessage => 'reset_password_message'.tr();

  static String get forgetTitle => 'forgetTitle'.tr();

  static String get resetPass => 'resetPass'.tr();

  static String get invalidEmail => 'invalid_email'.tr();

  static String get wrongPassword => 'wrong_password'.tr();

  static String get userNotFound => 'user_not_found'.tr();

  static String get emailAlreadyInUse => 'email_already_in_use'.tr();

  static String get operationNotAllowed => 'operation_not_allowed'.tr();

  static String get googleSignInConfigError =>
      'google_sign_in_config_error'.tr();

  static String get googleSignInCanceled => 'google_sign_in_canceled'.tr();

  static String get appleSignInFailed => 'apple_sign_in_failed'.tr();

  static String get appleSignInUnavailable => 'apple_sign_in_unavailable'.tr();

  static String get accountExistsWithDifferentCredential =>
      'account_exists_with_different_credential'.tr();

  static String get weakPassword => 'weak_password'.tr();

  static String get unexpectedError => 'unexpected_error'.tr();

  static String get rateLimitExceeded => 'rate_limit_exceeded'.tr();

  static String get wrongEmailPass => 'wrongEmailPass'.tr();

  static String get unknownRole => 'unknownRole'.tr();

  static String get cats => 'cats'.tr();

  static String get popularNow => 'popularNow'.tr();

  static String get homeGreetingMorning => 'home_greeting_morning'.tr();

  static String get homeGreetingAfternoon => 'home_greeting_afternoon'.tr();

  static String get homeGreetingEvening => 'home_greeting_evening'.tr();

  static String homeHeroSubtitle(int count) =>
      'home_hero_subtitle'.tr(namedArgs: {'count': '$count'});

  static String get homeTodaysPick => 'home_todays_pick'.tr();

  static String get homeTodaysPickHint => 'home_todays_pick_hint'.tr();

  static String get homePlayNow => 'home_play_now'.tr();

  static String get homeMoodMix => 'home_mood_mix'.tr();

  static String get homeMoodMixHint => 'home_mood_mix_hint'.tr();

  static String get homeMoodMixIdle => 'home_mood_mix_idle'.tr();

  static String get homeMoodMixFinding => 'home_mood_mix_finding'.tr();

  static String get homeMoodMixResult => 'home_mood_mix_result'.tr();

  static String get homeMoodMixEmpty => 'home_mood_mix_empty'.tr();

  static String get homeMoodMixAgain => 'home_mood_mix_again'.tr();

  static String get homeMoodChill => 'home_mood_chill'.tr();

  static String get homeMoodLaugh => 'home_mood_laugh'.tr();

  static String get homeMoodCurious => 'home_mood_curious'.tr();

  static String get homeMoodGrow => 'home_mood_grow'.tr();

  static String get homeMoodStories => 'home_mood_stories'.tr();

  static String get homeMoodFocus => 'home_mood_focus'.tr();

  static String get homeTopListeners => 'home_top_listeners'.tr();

  static String get homeTopListenersHint => 'home_top_listeners_hint'.tr();

  static String get homeTopListenersEmpty => 'home_top_listeners_empty'.tr();

  static String get homeTopListenersYou => 'home_top_listeners_you'.tr();

  static String homeTopListenersPoints(int n) =>
      'home_top_listeners_points'.tr(namedArgs: {'n': '$n'});

  static String get homeTopListenersCheerTitle =>
      'home_top_listeners_cheer_title'.tr();

  static String get homeTopListenersCheerHint =>
      'home_top_listeners_cheer_hint'.tr();

  static String get homeTopListenersCheerCongrats =>
      'home_top_listeners_cheer_congrats'.tr();

  static String get homeTopListenersCheerSupport =>
      'home_top_listeners_cheer_support'.tr();

  static String get homeTopListenersCheerFire =>
      'home_top_listeners_cheer_fire'.tr();

  static String get homeTopListenersCheerKeepGoing =>
      'home_top_listeners_cheer_keep_going'.tr();

  static String get homeTopListenersCheerSent =>
      'home_top_listeners_cheer_sent'.tr();

  static String get homeTopListenersCheerAlready =>
      'home_top_listeners_cheer_already'.tr();

  static String get homeTopListenersCheerFailed =>
      'home_top_listeners_cheer_failed'.tr();

  static String get homeTopListenersCheerSelf =>
      'home_top_listeners_cheer_self'.tr();

  static String get homeTopListenersCheerNotifTitle =>
      'home_top_listeners_cheer_notif_title'.tr();

  static String homeTopListenersCheerCongratsBody(String name) =>
      'home_top_listeners_cheer_congrats_body'.tr(namedArgs: {'name': name});

  static String homeTopListenersCheerSupportBody(String name) =>
      'home_top_listeners_cheer_support_body'.tr(namedArgs: {'name': name});

  static String homeTopListenersCheerFireBody(String name) =>
      'home_top_listeners_cheer_fire_body'.tr(namedArgs: {'name': name});

  static String homeTopListenersCheerKeepGoingBody(String name) =>
      'home_top_listeners_cheer_keep_going_body'.tr(namedArgs: {'name': name});

  static String get topListenerShareTitle => 'top_listener_share_title'.tr();

  static String get topListenerShareSubtitle =>
      'top_listener_share_subtitle'.tr();

  static String get topListenerShareCta => 'top_listener_share_cta'.tr();

  static String get topListenerShareRising => 'top_listener_share_rising'.tr();

  static String get topListenerShareFailed => 'top_listener_share_failed'.tr();

  static String topListenerShareRank(int rank) =>
      'top_listener_share_rank'.tr(namedArgs: {'rank': '$rank'});

  static String topListenerShareCaption(String rank, int points, String app) =>
      'top_listener_share_caption'.tr(
        namedArgs: {'rank': rank, 'points': '$points', 'app': app},
      );

  static String homeSavedChip(int count) =>
      'home_saved_chip'.tr(namedArgs: {'count': '$count'});

  static String get selectPodcasts => 'select_podcasts'.tr();

  static String get totalSelectionLimit => 'total_selection_limit'.tr();

  static String get error => 'error'.tr();

  static String get noPodcasts => 'no_podcasts'.tr();

  static String get startPlan => 'start_plan'.tr();

  static String get favourites => 'favourites'.tr();

  static String get navHome => 'nav_home'.tr();

  static String get navContinue => 'nav_continue'.tr();

  static String get continueTabEmpty => 'continue_tab_empty'.tr();

  static String get continueChartTitle => 'continue_chart_title'.tr();

  static String continueOfGoal(int current, int target) => 'continue_of_goal'
      .tr(namedArgs: {'current': '$current', 'target': '$target'});

  static String get continueGoals => 'continue_goals'.tr();

  static String get continueGoalDaily => 'continue_goal_daily'.tr();

  static String get continueGoalWeekly => 'continue_goal_weekly'.tr();

  static String get continueSetGoal => 'continue_set_goal'.tr();

  static String get continueEpisodesToday => 'continue_episodes_today'.tr();

  static String get continueEpisodesWeek => 'continue_episodes_week'.tr();

  static String continueMinutesShort(int n) =>
      'continue_minutes_short'.tr(namedArgs: {'n': '$n'});

  static String get continueRandom => 'continue_random'.tr();

  static String get continueRandomEmpty => 'continue_random_empty'.tr();

  static String get continuePlusFinishToday =>
      'continue_plus_finish_today'.tr();
  static String get continuePlusFinishTodayHint =>
      'continue_plus_finish_today_hint'.tr();
  static String get continuePlusCatchUp => 'continue_plus_catch_up'.tr();
  static String get continuePlusCatchUpHint =>
      'continue_plus_catch_up_hint'.tr();
  static String get continuePlusInsights => 'continue_plus_insights'.tr();
  static String get continuePlusInsightsLocked =>
      'continue_plus_insights_locked'.tr();
  static String continuePlusInsightsMonth(int minutes) =>
      'continue_plus_insights_month'.tr(namedArgs: {'minutes': '$minutes'});
  static String continuePlusGoalHitRate(int days) =>
      'continue_plus_goal_hit_rate'.tr(namedArgs: {'days': '$days'});
  static String get continuePlusShareWeek => 'continue_plus_share_week'.tr();
  static String continuePlusShareWeekBody({
    required int weekMin,
    required int streak,
    required int goal,
  }) => 'continue_plus_share_week_body'.tr(
    namedArgs: {'weekMin': '$weekMin', 'streak': '$streak', 'goal': '$goal'},
  );
  static String get continuePlusEmptyQueue => 'continue_plus_empty_queue'.tr();
  static String get continuePlusGoalDone => 'continue_plus_goal_done'.tr();
  static String get premiumBenefitContinue => 'premium_benefit_continue'.tr();
  static String get premiumBenefitContinueDetail =>
      'premium_benefit_continue_detail'.tr();

  static String get scrollToTop => 'scroll_to_top'.tr();

  static String get navCommunity => 'nav_community'.tr();

  static String get homeTalkersSection => 'home_talkers_section'.tr();

  static String homeTalkersInCategory(String category) =>
      'home_talkers_in_category'.tr(namedArgs: {'category': category});

  static String get seeAll => 'see_all'.tr();

  static String get homePublishedSection => 'home_published_section'.tr();

  static String get egyptianPodcasts => 'egyptian_podcasts'.tr();

  static String get recommendedPodcasts => 'recommended_podcasts'.tr();

  static String get recommendedEpisodes => 'recommended_episodes'.tr();

  static String get navWriters => 'nav_writers'.tr();

  static String get navProfile => 'nav_profile'.tr();

  static String get inProgress => 'in_progress'.tr();

  static String get completed => 'completed'.tr();

  static String get editProfile => 'edit_profile'.tr();

  static String get listeningPlan => 'listening_plan'.tr();

  static String get noPlansYet => 'no_plans_yet'.tr();

  static String get createPlan => 'create_plan'.tr();

  static String get reload => 'reload'.tr();

  static String get daily => 'daily'.tr();

  static String get weekly => 'weekly'.tr();

  static String get monthly => 'monthly'.tr();

  static String get yearly => 'yearly'.tr();

  static String get searchResults => "searchResults".tr();

  static String get allEpisodes => "allEpisodes".tr();

  static String get allEpisodes2 => "allEpisodes2".tr();

  static String get close => "close".tr();

  static String get videoPlayerMinimize => "video_player_minimize".tr();

  static String get videoPlayerExpand => "video_player_expand".tr();

  static String get addToFav => "addedToFavs".tr();

  static String get removeFromFav => "removeFromFavs".tr();

  static String get addedToPlan => "added_to_plan".tr();

  static String get alreadyPlaying => "already_playing".tr();

  static String get replay => "replay".tr();

  static String get pleaseWait => "please_wait".tr();

  static String get createPodcastEpisode => "create_podcast_episode".tr();

  static String get title => "title".tr();

  static String get description => "description".tr();

  static String get selectAudioFile => "select_audio_file".tr();

  static String get audioSelected => "audio_selected".tr();

  static String get selectVideoFile => "select_video_file".tr();

  static String get videoSelected => "video_selected".tr();

  static String get contentTypeAudio => "content_type_audio".tr();

  static String get contentTypeRss => "content_type_rss".tr();

  static String get pasteLinkHere => "paste_link_here".tr();

  static String get pasteYoutubeLink => "paste_youtube_link".tr();

  static String get pasteRssLink => "paste_rss_link".tr();

  static String get directMediaLinkHint => "direct_media_link_hint".tr();

  static String get whatIsRss => "what_is_rss".tr();

  static String get rssInfoBody => "rss_info_body".tr();

  static String get rssInfoBullets => "rss_info_bullets".tr();

  static String get orDivider => "or".tr();

  static String get video => "video".tr();

  static String get pleaseFillAllFields => "please_fill_all_fields".tr();

  static String get podcastPublishedSuccessfully =>
      "podcast_published_successfully".tr();

  static String get publishPodcast => "publish_podcast".tr();

  static String get publishPodcastEpisode => "publish_podcast_episode".tr();

  static String get loading => "loading".tr();

  static String get noYet => "noYet".tr();

  static String get howFeeling => "howFeeling".tr();

  static String get selectYourMood => "select_your_mood".tr();

  static String get happy => "happy".tr();

  static String get relaxed => "relaxed".tr();

  static String get sad => "sad".tr();

  static String get stressed => "stressed".tr();

  static String get bored => "bored".tr();

  static String get continuee => "continuee".tr();

  static String get invalidData => "invalidData".tr();

  static String get podcastDetails => "podcast_details".tr();

  static String get completions => "completions".tr();

  static String get views => "views".tr();

  static String get reviews => "reviews".tr();

  static String get userReviews => "user_reviews".tr();

  static String get searchPodcasts => "search_podcasts".tr();

  static String get browseByCategory => "browse_by_category".tr();

  static String get startTypingSearch => "start_typing_search".tr();

  static String get noPodcastsFound => "no_podcasts_found".tr();

  static String get cancel => "cancel".tr();

  static String get submit => "submit".tr();

  static String get reLoginRequired => "re_login_required".tr();

  static String get selectTargetPodcasts => "select_target_podcasts".tr();

  static String get selectAtLeastOne => "select_at_least_one".tr();

  static String get clearAllProgress => "clear_all_progress".tr();

  static String get clearProgressConfirmation =>
      "clear_progress_confirmation".tr();

  static String get delete => "delete".tr();

  static String get noInProgressEpisodes => "no_in_progress_episodes".tr();

  static String get search => "search".tr();

  static String get rateAndReview => "rate_and_review".tr();

  static String get shareThoughts => "share_thoughts".tr();

  static String get tapStarToRate => "tap_star_to_rate".tr();

  static String get youRatedThis => "you_rated_this".tr();

  static String get writeReviewHint => "write_review_hint".tr();

  static String get selectRatingError => "select_rating_error".tr();

  static String get writeReviewError => "write_review_error".tr();

  static String get feedbackThanks => "feedback_thanks".tr();

  static String get changeProfileInfo => "change_profile_info".tr();

  static String get pleaseEnterUsername => "please_enter_username".tr();

  static String get username => "username".tr();

  static String get profileChangedSuccessfully =>
      "profile_changed_successfully".tr();

  static String get saveChanges => "save_changes".tr();

  static String get saving => "saving".tr();

  static String get changePassword => "change_password".tr();

  static String get oldPassword => "old_password".tr();

  static String get newPassword => "new_password".tr();

  static String get confirmNewPassword => "confirm_new_password".tr();

  static String get passwordChangedSuccessfully =>
      "password_changed_successfully".tr();

  static String get updatePassword => "update_password".tr();

  static String get pleaseEnterAllFields => "please_enter_all_fields".tr();

  static String get logout => "logout".tr();

  static String get confirmLogout => "confirm_logout".tr();

  static String get confirmLogoutMessage => "confirm_logout_message".tr();

  static String get deleteAccount => "delete_account".tr();

  static String get confirmDeletion => "confirm_deletion".tr();

  static String get confirmDeletionMessage => "confirm_deletion_message".tr();

  static String get reLoginRequiredMessage => "re_login_required_message".tr();

  static String get genreArts => "genre_arts".tr();

  static String get genreBusiness => "genre_business".tr();

  static String get genreBusinessCareers => "genre_business_careers".tr();

  static String get genreBusinessEntrepreneurship =>
      "genre_business_entrepreneurship".tr();

  static String get genreBusinessInvesting => "genre_business_investing".tr();

  static String get genreBusinessManagement => "genre_business_management".tr();

  static String get genreBusinessMarketing => "genre_business_marketing".tr();

  static String get genreBusinessNonProfit => "genre_business_non_profit".tr();

  static String get genreComedy => "genre_comedy".tr();

  static String get genreEducation => "genre_education".tr();

  static String get genreLanguageLearning => "genre_language_learning".tr();

  static String get genreSelfImprovement => "genre_self_improvement".tr();

  static String get genreFiction => "genre_fiction".tr();

  static String get genreGovernment => "genre_government".tr();

  static String get genreHealthFitness => "genre_health_fitness".tr();

  static String get genreHistory => "genre_history".tr();

  static String get genreMusic => "genre_music".tr();

  static String get genreNews => "genre_news".tr();

  static String get genreNewsBusiness => "genre_news_business".tr();

  static String get genreSpiritualityReligion =>
      "genre_spirituality_religion".tr();

  static String get genreScience => "genre_science".tr();

  static String get genreSocietyCulture => "genre_society_culture".tr();

  static String get genreSports => "genre_sports".tr();

  static String get genreTechnology => "genre_technology".tr();

  static String get genreTrueCrime => "genre_true_crime".tr();

  static String get genreTvFilm => "genre_tv_film".tr();

  static String get noFavYet => "noFavYet".tr();

  static String get youPlan => "youPlan".tr();

  static String get selectedPodcasts => "selectedPodcasts".tr();

  static String get dailyGoal => "dailyGoal".tr();

  static String get weeklyGoal => "weeklyGoal".tr();

  static String get monthlyGoal => "monthlyGoal".tr();

  static String get yearlyGoal => "yearlyGoal".tr();

  static String get podcasts => "podcasts".tr();

  static String get totalActivty => "totalActivty".tr();

  static String get descScience => "desc_science".tr();

  static String get descEducation => "desc_education".tr();

  static String get descNews => "desc_news".tr();

  static String get descHealth => "desc_health".tr();

  static String get descBusiness => "desc_business".tr();

  static String get descArts => "desc_arts".tr();

  static String get descMusic => "desc_music".tr();

  static String get descPodcasts => "desc_podcasts".tr();

  static String get descSpirituality => "desc_spirituality".tr();

  static String get descLanguageLearning => "desc_language_learning".tr();

  static String get descSelfImprovement => "desc_self_improvement".tr();

  static String get descSports => "desc_sports".tr();

  static String get descComedy => "desc_comedy".tr();

  static String get descFiction => "desc_fiction".tr();

  static String get descGovernment => "desc_government".tr();

  static String get descHistory => "desc_history".tr();

  static String get descSocietyCulture => "desc_society_culture".tr();

  static String get descTechnology => "desc_technology".tr();

  static String get descTrueCrime => "desc_true_crime".tr();

  static String get descTvFilm => "desc_tv_film".tr();

  static String get shareYourStory => "share_your_story".tr();

  static String get bannerTalkerDesc => "banner_talker_desc".tr();

  static String get rateAppTitle => "rate_app_title".tr();

  static String get rateAppSubtitle => "rate_app_subtitle".tr();

  static String get rateAppOnGooglePlay => "rate_app_on_google_play".tr();

  static String get rateAppOpenFailed => "rate_app_open_failed".tr();

  static String get joyBannerTitle => "joy_banner_title".tr();

  static String get joyBannerSubtitle => "joy_banner_subtitle".tr();

  static String get joyBannerCta => "joy_banner_cta".tr();

  static String get joyBannerOpenFailed => "joy_banner_open_failed".tr();

  static String get reminderyBannerTitle => "remindery_banner_title".tr();

  static String get reminderyBannerSubtitle => "remindery_banner_subtitle".tr();

  static String get reminderyBannerCta => "remindery_banner_cta".tr();

  static String get reminderyBannerAd => "remindery_banner_ad".tr();

  static String get pocketlyBannerTitle => "pocketly_banner_title".tr();

  static String get pocketlyBannerSubtitle => "pocketly_banner_subtitle".tr();

  static String get pocketlyBannerCta => "pocketly_banner_cta".tr();

  static String get playoBannerTitle => "playo_banner_title".tr();

  static String get playoBannerSubtitle => "playo_banner_subtitle".tr();

  static String get playoBannerCta => "playo_banner_cta".tr();

  static String get switchToCreator => "switch_to_creator".tr();

  static String get items => "items".tr();

  static String get noInternet => "no_internet".tr();

  static String get failedLoadProfile => "failed_load_profile".tr();

  static String get tryAgain => "try_again".tr();

  static String get yes => "yes".tr();

  static String get noDataReceived => "no_data_received".tr();

  static String get saveAs => "save_as".tr();

  static String get fileSavedSuccessfully => "file_saved_successfully".tr();

  static String downloadFailed(String error) =>
      "download_failed".tr(namedArgs: {'error': error});

  static String get forgetPassFriendly => "forgetPassFriendly".tr();

  static String get checkYourSpam => "checkYourSpam".tr();

  static String get pleaseSelect => "pleaseSelect".tr();

  static String get noEpsiodesYet => "noEpsiodesYet".tr();

  static String get noCompletedEpisodes => "no_completed_episodes".tr();

  static String get sureE => "sureE".tr();

  static String get selectCatOne => "selectCatOne".tr();

  static String get recordingSaved => "recording_saved".tr();

  static String get recordFirst => "record_first".tr();

  static String get magicMontageApplied => "magic_montage_applied".tr();

  static String get podcastStudio => "podcast_studio".tr();

  static String get uploadClean => "upload_clean".tr();

  static String get masterPublish => "master_publish".tr();

  static String get recording => "recording".tr();

  static String get recordAnotherTake => "record_another_take".tr();

  static String get previewRecording => "preview_recording".tr();

  static String get startStudioRecording => "start_studio_recording".tr();

  static String get generateFull => "generate_full".tr();

  static String get aiScriptHint => "ai_script_hint".tr();

  static String get readFullScript => "read_full_script".tr();

  static String get montageEnhancements => "montage_enhancements".tr();

  static String get magicMaster => "magic_master".tr();

  static String get studioPlanner => "studio_planner".tr();

  static String get applyAsEpisodeScript => "apply_as_episode_script".tr();

  static String get developEpisodeIdeaHint => "develop_episode_idea_hint".tr();

  static String get ideationLab => "ideation_lab".tr();

  static String get whatIsBigIdea => "what_is_big_idea".tr();

  static String get helpDevelopingIdea => "help_developing_idea".tr();

  static String get clarityBoost => "clarity_boost".tr();

  static String get radioDeep => "radio_deep".tr();

  static String get dynamicPace => "dynamic_pace".tr();

  static String get proStudioReverb => "pro_studio_reverb".tr();

  static String get masteringEpisode => "mastering_episode".tr();

  static String get applyingFxSyncing => "applying_fx_syncing".tr();

  static String get editPodcast => "editPodcast".tr();

  static String get likes => "likes".tr();

  static String get deleteE => "deleteE".tr();

  static String get deletee => "deletee".tr();

  static String get statics => "statics".tr();

  static String get switchListener => "switchListener".tr();

  static String get episodePerformance => "episodePerformance".tr();

  static String get publish => "publish".tr();

  static String get inspiration => "inspiration".tr();

  static String get podcastsE => "podcastsE".tr();

  static String get seriesTab => "series_tab".tr();

  static String get seriesTabSubtitle => "series_tab_subtitle".tr();

  static String get seriesTitle => "series_title".tr();

  static String get seriesDescription => "series_description".tr();

  static String get seriesCategory => "series_category".tr();

  static String get episodeCategoryHint => "episode_category_hint".tr();

  static String get episodeCategoryExisting => "episode_category_existing".tr();

  static String get seriesPackageHint => "series_package_hint".tr();

  static String get seriesPickCategoryFirst =>
      "series_pick_category_first".tr();

  static String get createSeries => "create_series".tr();

  static String get createdSeries => "created_series".tr();

  static String get noSeriesYet => "no_series_yet".tr();

  static String get seriesFillRequired => "series_fill_required".tr();

  static String get seriesCreated => "series_created".tr();

  static String get seriesPackageNotFound => "series_package_not_found".tr();

  static String get interests => "interests".tr();

  static String get editInterestsHint => "edit_interests_hint".tr();

  static String get interestsUpdated => "interests_updated".tr();

  static String get coachSectionTitle => "coach_section_title".tr();

  static String get coachChange => "coach_change".tr();

  static String get coachRenameTitle => "coach_rename_title".tr();

  static String get coachRenameHint => "coach_rename_hint".tr();

  static String get coachNameUpdated => "coach_name_updated".tr();

  static String get coachInterestsTitle => "coach_interests_title".tr();

  static String get coachInterestsHint => "coach_interests_hint".tr();

  static String get coachInterestsUpdated => "coach_interests_updated".tr();

  static String get coachInterestsDefaults => "coach_interests_defaults".tr();

  static String get coachPickTitle => "coach_pick_title".tr();

  static String get coachPickHint => "coach_pick_hint".tr();

  static String get coachPickRequired => "coach_pick_required".tr();

  static String get coachUpdated => "coach_updated".tr();

  static String get coachListenNow => "coach_listen_now".tr();

  static String get coachWriteUnderstanding => "coach_write_understanding".tr();

  static String get coachReflectionPrompt => "coach_reflection_prompt".tr();

  static String get coachReflectionPrompt2 => "coach_reflection_prompt_2".tr();

  static String get coachReflectionPrompt3 => "coach_reflection_prompt_3".tr();

  static String get coachReflectionSave => "coach_reflection_save".tr();

  static String get coachReflectionSaved => "coach_reflection_saved".tr();

  static String get coachReflectionEmpty => "coach_reflection_empty".tr();

  static String get coachFindingPodcast => "coach_finding_podcast".tr();

  static String get coachFindingPlaylist => "coach_finding_playlist".tr();

  static String get coachPickedForYou => "coach_picked_for_you".tr();

  static String get coachPlaylistForYou => "coach_playlist_for_you".tr();

  static String coachPlaylistCount(int n) =>
      "coach_playlist_count".tr(namedArgs: {'n': '$n'});

  static String get coachStartPlaylist => "coach_start_playlist".tr();

  static String get coachAnotherPick => "coach_another_pick".tr();

  static String get coachRecommendEmpty => "coach_recommend_empty".tr();

  static String get coachReflectionNeedEpisode =>
      "coach_reflection_need_episode".tr();

  static String get coachPointsTitle => "coach_points_title".tr();

  static String coachPointsShort(int n) =>
      "coach_points_short".tr(namedArgs: {'n': '$n'});

  static String coachPointsTotal(int n) =>
      "coach_points_total".tr(namedArgs: {'n': '$n'});

  static String coachPointsHowTo(
    int listen,
    int reflect,
    int playlist,
    int challenge,
  ) => "coach_points_how_to".tr(
    namedArgs: {
      'listen': '$listen',
      'reflect': '$reflect',
      'playlist': '$playlist',
      'challenge': '$challenge',
    },
  );

  static String coachPointsEarnedListen(int points, String name) =>
      "coach_points_earned_listen".tr(
        namedArgs: {'points': '$points', 'name': name},
      );

  static String coachPointsEarnedReflection(int points, String name) =>
      "coach_points_earned_reflection".tr(
        namedArgs: {'points': '$points', 'name': name},
      );

  static String coachPointsEarnedPlaylist(int points, String name) =>
      "coach_points_earned_playlist".tr(
        namedArgs: {'points': '$points', 'name': name},
      );

  static String coachPointsEarnedChallenge(int points, String name) =>
      "coach_points_earned_challenge".tr(
        namedArgs: {'points': '$points', 'name': name},
      );

  static String coachMilestoneUnlocked(String badge, int points) =>
      "coach_milestone_unlocked".tr(
        namedArgs: {'badge': badge, 'points': '$points'},
      );

  static String coachMilestoneTitle(String id) {
    switch (id) {
      case 'early_bird':
        return challengeEarlyBird;
      case 'enthusiast':
        return challengeEnthusiast;
      case 'knowledge_seeker':
        return challengeKnowledgeSeeker;
      case 'weekly_warrior':
        return challengeWeeklyWarrior;
      case 'streak_starter':
        return challengeStreakStarter;
      default:
        return id;
    }
  }

  static String coachWelcomeBackTitle(String name) =>
      "coach_welcome_back_title".tr(namedArgs: {'name': name});

  static String coachWelcomeBackBody(String name, int hours, int streak) =>
      "coach_welcome_back_body".tr(
        namedArgs: {'name': name, 'hours': '$hours', 'streak': '$streak'},
      );

  static String get coachWelcomeBackCta => "coach_welcome_back_cta".tr();

  static String get coachPointsBurstListen => "coach_points_burst_listen".tr();

  static String get coachPointsBurstReflect =>
      "coach_points_burst_reflect".tr();

  static String get coachPointsBurstPlaylist =>
      "coach_points_burst_playlist".tr();

  static String get coachPointsBurstChallenge =>
      "coach_points_burst_challenge".tr();

  static String get coachChallengeRewardHint =>
      "coach_challenge_reward_hint".tr();

  static String coachPromptChip(int n) =>
      "coach_prompt_chip".tr(namedArgs: {'n': '$n'});

  static String coachCompanionHello(String name) =>
      "coach_companion_hello".tr(namedArgs: {'name': name});

  static String coachCompanionSuggest(String category) =>
      "coach_companion_suggest".tr(namedArgs: {'category': category});

  static String coachCompanionSuggestPlaylist(
    String categories,
    int count,
    int points,
  ) => "coach_companion_suggest_playlist".tr(
    namedArgs: {
      'categories': categories,
      'count': '$count',
      'points': '$points',
    },
  );

  static String get coachNouraName => "coach_noura_name".tr();
  static String get coachNouraTitle => "coach_noura_title".tr();
  static String get coachNouraBio => "coach_noura_bio".tr();

  static String get coachRamiName => "coach_rami_name".tr();
  static String get coachRamiTitle => "coach_rami_title".tr();
  static String get coachRamiBio => "coach_rami_bio".tr();

  static String get coachLuluName => "coach_lulu_name".tr();
  static String get coachLuluTitle => "coach_lulu_title".tr();
  static String get coachLuluBio => "coach_lulu_bio".tr();

  static String get coachZiadName => "coach_ziad_name".tr();
  static String get coachZiadTitle => "coach_ziad_title".tr();
  static String get coachZiadBio => "coach_ziad_bio".tr();

  static String get coachMiraName => "coach_mira_name".tr();
  static String get coachMiraTitle => "coach_mira_title".tr();
  static String get coachMiraBio => "coach_mira_bio".tr();

  static String get coachSaraName => "coach_sara_name".tr();
  static String get coachSaraTitle => "coach_sara_title".tr();
  static String get coachSaraBio => "coach_sara_bio".tr();

  static String get coachOmarName => "coach_omar_name".tr();
  static String get coachOmarTitle => "coach_omar_title".tr();
  static String get coachOmarBio => "coach_omar_bio".tr();

  static String get coachYaraName => "coach_yara_name".tr();
  static String get coachYaraTitle => "coach_yara_title".tr();
  static String get coachYaraBio => "coach_yara_bio".tr();

  static String get coachKareemName => "coach_kareem_name".tr();
  static String get coachKareemTitle => "coach_kareem_title".tr();
  static String get coachKareemBio => "coach_kareem_bio".tr();

  static String get editorsChoice => "editors_choice".tr();

  static String get featured => "featured".tr();

  static String get jumpBackIn => "jump_back_in".tr();

  static String watchOnYoutube(String name) =>
      "watch_on_youtube".tr(namedArgs: {'name': name});

  static String newRelease(String name) =>
      "new_release".tr(namedArgs: {'name': name});

  static String get discover => "discover".tr();

  static String get all => "all".tr();

  static String episodesCount(int count) =>
      "episodes_count".tr(namedArgs: {'count': count.toString()});

  static String get noResultsFound => "no_results_found".tr();

  static String get tryAdjustingSearch => "try_adjusting_search".tr();

  static String get youtube => "youtube".tr();

  static String get podcast => "podcast".tr();

  static String get playingNext => "playingNext".tr();

  static String get published => "publsihed".tr();

  static String get quran => "quran".tr();

  static String get noActivePlans => "no_active_plans".tr();

  static String get browsePodcastsAddPlan => "browse_podcasts_add_plan".tr();

  static String get deletePodcast => "delete_podcast".tr();

  static String get deletePodcastConfirm => "delete_podcast_confirm".tr();

  static String get deletePodcastAction => "delete_podcast_action".tr();

  static String get selectChannelPhoto => "select_channel_photoo".tr();

  static String get overview => "overview".tr();

  static String get episodePerformanceDetail => "episode_performance".tr();

  static String get yourPodcastsAppearHere => "yourPodcastsAppearHere".tr();

  static String get episodes => "episodes".tr();

  static String get noStatsYet => "noStatsYet".tr();

  static String get settings => "settings".tr();

  static String get fullEpisodeScript => "fullEpisodeScript".tr();

  static String get selectImage => "selectImage".tr();

  static String get titleChannel => "titleChannel".tr();

  static String get descChannel => "descChannel".tr();

  static String get createChannel => "createChannel".tr();

  static String get updateChannel => "updateChannel".tr();

  static String get uploadSuccess => "upload_success".tr();

  static String get uploadCancelled => "upload_cancelled".tr();

  static String get uploading => "uploading".tr();

  static String get processing => "processing".tr();

  static String get micPermissionDenied => "mic_perm_denied".tr();

  static String get aiScriptPrompt => "ai_script_prompt".tr();

  static String get topicAi => "topic_ai".tr();

  static String get topicOceans => "topic_oceans".tr();

  static String get topicSelfImprovement => "topic_self_improvement".tr();

  static String get topicHistory => "topic_history".tr();

  static String get topicSpace => "topic_space".tr();

  static String get topicMinimalism => "topic_minimalism".tr();

  static String get topicMentalHealth => "topic_mental_health".tr();

  static String get topicGaming => "topic_gaming".tr();

  static String get suggestAi => "suggest_ai".tr();

  static String get suggestOceans => "suggest_oceans".tr();

  static String get suggestMentalHealth => "suggest_mental_health".tr();

  static String get suggestSpace => "suggest_space".tr();

  static String get suggestGaming => "suggest_gaming".tr();

  static String get suggestMinimalism => "suggest_minimalism".tr();
  static String get like => "like".tr();
  static String get plan => "plan".tr();
  static String get share => "share".tr();

  static String get unableToShare => "unable_to_share".tr();

  static String get episodeShareCardTitle => "episode_share_card_title".tr();

  static String get listenWithMe => "listen_with_me".tr();

  static String get shareWhatsApp => "share_whatsapp".tr();

  static String get shareImage => "share_image".tr();

  static String get shareLink => "share_link".tr();

  static String get linkCopied => "link_copied".tr();

  static String get episodeShareFailed => "episode_share_failed".tr();

  static String episodeShareCaption(String title, String url) =>
      "episode_share_caption".tr(namedArgs: {'title': title, 'url': url});
  static String get download => "download".tr();

  static String get offlineLibrary => "offline_library".tr();

  static String get offlineLibraryEmptySubtitle =>
      "offline_library_empty_subtitle".tr();

  static String offlineLibraryCount(int count, String size) =>
      "offline_library_count".tr(namedArgs: {'count': '$count', 'size': size});

  static String offlineEpisodesSaved(int count) =>
      "offline_episodes_saved".tr(namedArgs: {'count': '$count'});

  static String get downloadedEmpty => "downloaded_empty".tr();

  static String get downloadedEmptyHint => "downloaded_empty_hint".tr();

  static String get downloadStarted => "download_started".tr();

  static String get downloadComplete => "download_complete".tr();

  static String get downloadRemoved => "download_removed".tr();

  static String get cannotDownloadEpisode => "cannot_download_episode".tr();

  static String get deleteDownload => "delete_download".tr();

  static String get deleteDownloadConfirm => "delete_download_confirm".tr();

  static String get savedOffline => "saved_offline".tr();

  static String downloadingPercent(int percent) =>
      "downloading_percent".tr(namedArgs: {'percent': '$percent'});

  static String get downloadFailedGeneric => "download_failed_generic".tr();
  static String get maxVolume => "maxVolume".tr();
  static String get selectSomethingToOpenFirst =>
      "select_something_to_open_first".tr();
  static String get mystery_discovery => "mystery_discovery".tr();
  static String get discovery_desc => "discovery_desc".tr();
  static String get comments => "comments".tr();

  static String get noShort => "no".tr();

  static String get pleaseLoginFirst => "please_login_first".tr();

  static String get reviewSubmitted => "review_submitted".tr();

  static String get ratingSubmitted => "rating_submitted".tr();

  static String get likeRemoved => "like_removed".tr();

  static String get likeSent => "like_sent".tr();

  static String get unsubscribedFromNotifications =>
      "unsubscribed_from_notifications".tr();

  static String get subscribedToNotifications =>
      "subscribed_to_notifications".tr();

  static String get problemLoadingPodcast => "problem_loading_podcast".tr();

  static String get reviewsAndComments => "reviews_and_comments".tr();

  static String get noReviewsYetPrompt => "no_reviews_yet_prompt".tr();

  static String get youtubeVideo => "youtube_video".tr();

  static String get nowPlaying => "now_playing".tr();

  static String get paused => "paused".tr();

  static String get allNotifications => "all_notifications".tr();

  static String get clearAllNotifications => "clear_all_notifications".tr();

  static String get clearNotificationsConfirm =>
      "clear_notifications_confirm".tr();

  static String get notificationsNewest => "notifications_newest".tr();

  static String get notificationsOldest => "notifications_oldest".tr();

  static String get episodeOrderRandom => "episode_order_random".tr();

  static String get noNotificationsYet => "no_notifications_yet".tr();

  static String get genericNotification => "generic_notification".tr();

  static String notificationsInboxHint(int count) =>
      "notifications_inbox_count".tr(namedArgs: {'count': '$count'});

  static String get notificationsEmptyHint => "notifications_empty_hint".tr();

  static String get notificationsToday => "notifications_today".tr();

  static String get notificationsEarlier => "notifications_earlier".tr();

  static String get notificationJustNow => "notification_just_now".tr();

  static String get yesterday => "yesterday".tr();

  static String notificationMinutesAgo(int minutes) =>
      "notification_minutes_ago".tr(namedArgs: {'minutes': '$minutes'});

  static String notificationHoursAgo(int hours) =>
      "notification_hours_ago".tr(namedArgs: {'hours': '$hours'});

  static String get notificationKindLike => "notification_kind_like".tr();

  static String get notificationKindComment => "notification_kind_comment".tr();

  static String get notificationKindReply => "notification_kind_reply".tr();

  static String get notificationKindSuggestion =>
      "notification_kind_suggestion".tr();

  static String get notificationKindEpisode => "notification_kind_episode".tr();

  static String get notificationKindArticle => "notification_kind_article".tr();

  static String get notificationKindChallenge =>
      "notification_kind_challenge".tr();

  static String get notificationKindCheer => "notification_kind_cheer".tr();

  static String get notificationKindClub => "notification_kind_club".tr();

  static String get notificationKindFollow => "notification_kind_follow".tr();

  static String get noSignal => "no_signal".tr();

  static String get couldNotOpenThisVideo => "could_not_open_this_video".tr();

  static String get darkMode => "dark_mode".tr();

  static String get lightMode => "light_mode".tr();

  static String get appearance => "appearance".tr();

  static String get account => "account".tr();

  static String get deleteEpisodeTitle => "delete_episode_title".tr();

  static String get deleteEpisodeConfirm => "delete_episode_confirm".tr();

  static String get sendReply => "send_reply".tr();

  static String get replyToReview => "reply_to_review".tr();

  static String get replyToYourReview => "reply_to_your_review".tr();

  static String get writeYourReplyHint => "write_your_reply_hint".tr();

  static String get failedToUpdateReviewLike =>
      "failed_to_update_review_like".tr();

  static String get replySent => "reply_sent".tr();

  static String get failedToSendReply => "failed_to_send_reply".tr();

  static String get noReviewsYet => "no_reviews_yet".tr();

  static String talkerReplyPrefix(String text) =>
      "talker_reply_prefix".tr(namedArgs: {'text': text});

  static String get quranOnly => "quran_only".tr();

  static String get clearFilters => "clear_filters".tr();

  static String get favoritesFilteredQuran => "favorites_filtered_quran".tr();

  static String get favoritesAll => "favorites_all".tr();

  static String favoritesLibrarySubtitle(int episodes, int shows) =>
      "favorites_library_subtitle".tr(
        namedArgs: {'episodes': '$episodes', 'shows': '$shows'},
      );

  static String get favoritesEpisodes => "favorites_episodes".tr();

  static String get favoritesShows => "favorites_shows".tr();

  static String get favoritesPodcasts => "favorites_podcasts".tr();

  static String get favoritesVideo => "favorites_video".tr();

  static String get favoritesPlayAll => "favorites_play_all".tr();

  static String get favoritesShuffle => "favorites_shuffle".tr();

  static String get favoritesResume => "favorites_resume".tr();

  static String get favoritesSearchHint => "favorites_search_hint".tr();

  static String get favoritesUnsave => "favorites_unsave".tr();

  static String get favoritesAddToPlaylist => "favorites_add_to_playlist".tr();

  static String get noFavYetDetail => "noFavYet_detail".tr();

  static String favoritesSavedCount(int n) =>
      "favorites_saved_count".tr(namedArgs: {'n': '$n'});

  static String magicChoice(String name) =>
      "magic_choice".tr(namedArgs: {'name': name});

  static String get failedLoadMorePodcasts => "failed_load_more_podcasts".tr();

  static String get rateChannel => "rate_channel".tr();

  static String get rate => "rate".tr();

  static String toastErrorWithMessage(String message) =>
      "toast_error_with_message".tr(namedArgs: {'message': message});

  static String get subscribe => "subscribe".tr();

  static String get subscribed => "subscribed".tr();

  static String get reLoginToDeleteAccount => "re_login_to_delete_account".tr();

  static String get enableNotifications => "enable_notifications".tr();

  static String get disableNotifications => "disable_notifications".tr();

  static String get announceNewEpisode => "announce_new_episode".tr();

  static String announceNewEpisodeHint(int remaining, int max) =>
      "announce_new_episode_hint".tr(
        namedArgs: {'remaining': '$remaining', 'max': '$max'},
      );

  static String announceNewEpisodeNoneLeft(int max) =>
      "announce_new_episode_none_left".tr(namedArgs: {'max': '$max'});

  static String episodeBroadcastWeeklyLimit(int max) =>
      "episode_broadcast_weekly_limit".tr(namedArgs: {'max': '$max'});

  static String episodeBroadcastRemaining(int remaining, int max) =>
      "episode_broadcast_remaining".tr(
        namedArgs: {'remaining': '$remaining', 'max': '$max'},
      );

  static String get announceEpisodeTitle => "announce_episode_title".tr();

  static String get announceEpisodeEncourage =>
      "announce_episode_encourage".tr();

  static String get announceSuggestionsTitle =>
      "announce_suggestions_title".tr();

  static String get announceSuggestNewest => "announce_suggest_newest".tr();

  static String get announceSuggestNewestHint =>
      "announce_suggest_newest_hint".tr();

  static String get announceSuggestPopular => "announce_suggest_popular".tr();

  static String get announceSuggestPopularHint =>
      "announce_suggest_popular_hint".tr();

  static String get announceSuggestTrending => "announce_suggest_trending".tr();

  static String get announceSuggestTrendingHint =>
      "announce_suggest_trending_hint".tr();

  static String get announcePickEpisode => "announce_pick_episode".tr();

  static String get announceSendButton => "announce_send_button".tr();

  static String get announceLimitReachedShort =>
      "announce_limit_reached_short".tr();

  static String get announceNoEpisodes => "announce_no_episodes".tr();

  static String get announceBannerTitle => "announce_banner_title".tr();

  static String get announceBannerSubtitle => "announce_banner_subtitle".tr();

  static String get announceBannerCta => "announce_banner_cta".tr();

  static String get episodeAnnounceSuccess => "episode_announce_success".tr();

  static String get episodeAnnounceAlreadySent =>
      "episode_announce_already_sent".tr();

  static String get episodeAnnounceFailed => "episode_announce_failed".tr();

  static String get announceEpisodeTooltip => "announce_episode_tooltip".tr();

  static String get suggestToEveryone => "suggest_to_everyone".tr();

  static String get suggestToEveryoneTitle => "suggest_to_everyone_title".tr();

  static String suggestToEveryoneMessage(String title) =>
      "suggest_to_everyone_message".tr(namedArgs: {'title': title});

  static String listenerSuggestRemaining(int remaining, int max) =>
      "listener_suggest_remaining".tr(
        namedArgs: {'remaining': '$remaining', 'max': '$max'},
      );

  static String listenerSuggestDailyLimit(int max) =>
      "listener_suggest_daily_limit".tr(namedArgs: {'max': '$max'});

  static String get listenerSuggestSuccess => "listener_suggest_success".tr();

  static String get listenerSuggestAlreadySent =>
      "listener_suggest_already_sent".tr();

  static String get listenerSuggestFailed => "listener_suggest_failed".tr();

  static String get listenerSuggestSend => "listener_suggest_send".tr();

  static String get listenerSuggestNotificationTitle =>
      "listener_suggest_notification_title".tr();

  static String get continueListening => "continue_listening".tr();

  static String get clearContinueListening => "clear_continue_listening".tr();

  static String get clearContinueListeningConfirm =>
      "clear_continue_listening_confirm".tr();

  static String get removeContinueListening => "remove_continue_listening".tr();

  static String get removeContinueListeningConfirm =>
      "remove_continue_listening_confirm".tr();

  static String get polishAudioOneTap => "polish_audio_one_tap".tr();

  static String get allEpisodesLoaded => "all_episodes_loaded".tr();

  static String get performanceFlow => "performance_flow".tr();

  static String get last7EpisodesActivity => "last_7_episodes_activity".tr();

  static String get last7ArticlesActivity => "last_7_articles_activity".tr();

  static String episodeNumberShort(String n) =>
      "episode_number_short".tr(namedArgs: {'n': n});

  static String articleNumberShort(String n) =>
      "article_number_short".tr(namedArgs: {'n': n});

  static String get noArticleStats => "no_article_stats".tr();

  static String episodeFullLabel(String n) =>
      "episode_full_label".tr(namedArgs: {'n': n});

  static String get noResponseFromAi => "no_response_from_ai".tr();

  static String get levelPodcastLegend => "level_podcast_legend".tr();

  static String get levelPodcastGuru => "level_podcast_guru".tr();

  static String get levelActiveExplorer => "level_active_explorer".tr();

  static String get levelSteadyListener => "level_steady_listener".tr();

  static String get levelNoviceListener => "level_novice_listener".tr();

  static String get levelRankBronze => "level_rank_bronze".tr();

  static String get levelRankSilver => "level_rank_silver".tr();

  static String get levelRankGold => "level_rank_gold".tr();

  static String get levelRankPlatinum => "level_rank_platinum".tr();

  static String get levelRankDiamond => "level_rank_diamond".tr();

  static String levelBadgesHint(String rank, int level) =>
      "level_badges_hint".tr(namedArgs: {'rank': rank, 'level': '$level'});

  static String levelEpisodesProgress(String current, String target) =>
      "level_episodes_progress".tr(
        namedArgs: {'current': current, 'target': target},
      );

  static String get challengeEarlyBird => "challenge_early_bird".tr();

  static String get challengeEarlyBirdDesc => "challenge_early_bird_desc".tr();

  static String get challengeEnthusiast => "challenge_enthusiast".tr();

  static String get challengeEnthusiastDesc => "challenge_enthusiast_desc".tr();

  static String get challengeKnowledgeSeeker =>
      "challenge_knowledge_seeker".tr();

  static String get challengeKnowledgeSeekerDesc =>
      "challenge_knowledge_seeker_desc".tr();

  static String get holyQuran => "holy_quran".tr();

  static String get searchSurahHint => "search_surah_hint".tr();

  static String get noSurahFound => "no_surah_found".tr();

  static String surahDescription(String name, String count) =>
      "surah_description".tr(namedArgs: {'name': name, 'count': count});

  static String get quranBrowseByJuz => "quran_browse_by_juz".tr();

  static String get quranReciter => "quran_reciter".tr();

  static String quranReciterPremiumHint(int free, int premium) =>
      "quran_reciter_premium_hint".tr(
        namedArgs: {'free': '$free', 'premium': '$premium'},
      );

  static String get quranJuzAll => "quran_juz_all".tr();

  static String quranJuzN(int n) => "quran_juz_n".tr(namedArgs: {'n': '$n'});

  static String surahVersesShort(int n) =>
      "surah_verses_short".tr(namedArgs: {'n': '$n'});

  static String get quranSelectSurahs => "quran_select_surahs".tr();

  static String quranSelectedCount(int n) =>
      "quran_selected_count".tr(namedArgs: {'n': '$n'});

  static String quranPlayPlaylist(int n) =>
      "quran_play_playlist".tr(namedArgs: {'n': '$n'});

  static String get quranSelectAll => "quran_select_all".tr();

  static String get quranDeselectAll => "quran_deselect_all".tr();

  static String get newReviewCommentNotification =>
      "new_review_comment_notification".tr();

  static String get notificationNewLikeTitle =>
      "notification_new_like_title".tr();

  static String notificationNewLikeBody(String username) =>
      "notification_new_like_body".tr(namedArgs: {'username': username});

  static String notificationNewReviewBody(String username) =>
      "notification_new_review_body".tr(namedArgs: {'username': username});

  static String get notificationArticleCommentTitle =>
      "notification_article_comment_title".tr();

  static String notificationArticleLikeBody(String username) =>
      "notification_article_like_body".tr(namedArgs: {'username': username});

  static String notificationArticleCommentBody(String username) =>
      "notification_article_comment_body".tr(namedArgs: {'username': username});

  static String notificationArticleReplyBody(String username) =>
      "notification_article_reply_body".tr(namedArgs: {'username': username});

  static String get notificationNewReplyTitle =>
      "notification_new_reply_title".tr();

  static String reviewReplyNotificationBody(String episode) =>
      "review_reply_notification_body".tr(namedArgs: {'episode': episode});

  static String get recentSearches => "recent_searches".tr();

  static String get clearAll => "clear_all".tr();

  static String get loadingPodcastName => "loading_podcast_name".tr();

  static String get loadingPodcastRank => "loading_podcast_rank".tr();

  static String get recordMode => "record_mode".tr();

  static String get bubblePopTitle => "bubble_pop_title".tr();

  static String get bubblePopSubtitle => "bubble_pop_subtitle".tr();

  static String bubblesPopped(String n) =>
      "bubbles_popped".tr(namedArgs: {'n': n});

  static String get bubblePopReset => "bubble_pop_reset".tr();

  static String get bubblePopInvertGravity => "bubble_pop_invert_gravity".tr();

  static String get bubblePopPausedHint => "bubble_pop_paused_hint".tr();

  static String get driverMode => "driver_mode".tr();

  static String get driverModeSubtitle => "driver_mode_subtitle".tr();

  static String get driverModeHint => "driver_mode_hint".tr();

  static String get driverModeExit => "driver_mode_exit".tr();

  static String get driverModeBack15 => "driver_mode_back_15".tr();

  static String get driverModeForward30 => "driver_mode_forward_30".tr();

  static String get sleepTimerTitle => "sleep_timer_title".tr();

  static String get sleepTimerSubtitle => "sleep_timer_subtitle".tr();

  static String get sleepTimerEnded => "sleep_timer_ended".tr();

  static String get sleepTimerTurnOff => "sleep_timer_turn_off".tr();

  static String get sleepTimerActive => "sleep_timer_active".tr();

  static String get sleepTimerChoose => "sleep_timer_choose".tr();

  static String sleepTimerMinutes(int n) =>
      "sleep_timer_minutes".tr(namedArgs: {'n': '$n'});

  static String get playbackSpeed => "playback_speed".tr();

  static String get listeningStreak => "listening_streak".tr();

  static String streakDaysCount(int n) => n == 1
      ? "streak_days_count".tr(namedArgs: {'n': '$n'})
      : "streak_days_count_plural".tr(namedArgs: {'n': '$n'});

  static String get streakKeepGoing => "streak_keep_going".tr();

  static String get streakListenToday => "streak_listen_today".tr();

  static String get streakBest => "streak_best".tr();

  static String streakShare(int n) =>
      "streak_share".tr(namedArgs: {'n': '$n', 'app': appName});

  static String get streakShareTitle => "streak_share_title".tr();

  static String get streakShareSubtitle => "streak_share_subtitle".tr();

  static String get streakShareImage => "streak_share_image".tr();

  static String get streakShareFailed => "streak_share_failed".tr();

  static String streakShareFooter(String app) =>
      "streak_share_footer".tr(namedArgs: {'app': app});

  static String get weeklyInsights => "weekly_insights".tr();

  static String get insightsThisWeek => "insights_this_week".tr();

  static String get insightsAllTime => "insights_all_time".tr();

  static String get activeChallenges => "active_challenges".tr();

  static String get profileDailyGoalTitle => "profile_daily_goal_title".tr();

  static String profileDailyGoalProgress(String current, String target) =>
      "profile_daily_goal_progress".tr(
        namedArgs: {'current': current, 'target': target},
      );

  static String get profileDailyGoalDone => "profile_daily_goal_done".tr();

  static String get profileWeeklyGoalTitle => "profile_weekly_goal_title".tr();

  static String profileWeeklyGoalProgress(String current, String target) =>
      "profile_weekly_goal_progress".tr(
        namedArgs: {'current': current, 'target': target},
      );

  static String get profileWeeklyGoalDone => "profile_weekly_goal_done".tr();

  static String get profileFinishAnEpisode => "profile_finish_an_episode".tr();

  static String get profileNextMilestone => "profile_next_milestone".tr();

  static String profileMilestoneEpisodes(String n) =>
      "profile_milestone_episodes".tr(namedArgs: {'n': n});

  static String profileEpisodesLeft(String n) =>
      "profile_episodes_left".tr(namedArgs: {'n': n});

  static String get profileMotivationContinue =>
      "profile_motivation_continue".tr();

  static String get profileMotivationPlan => "profile_motivation_plan".tr();

  static String get profileMotivationDiscover =>
      "profile_motivation_discover".tr();

  static String get profileFeatures => "profile_features".tr();

  static String get profileMyArticles => "profile_my_articles".tr();

  static String get profileMyArticlesEmpty => "profile_my_articles_empty".tr();

  static String profileMyArticlesCount(int count) =>
      "profile_my_articles_count".tr(namedArgs: {'count': '$count'});

  static String get challengeDuel => "challenge_duel".tr();

  static String get challengeNew => "challenge_new".tr();

  static String get challengeIncoming => "challenge_incoming".tr();

  static String challengeIncomingCount(int n) =>
      "challenge_incoming_count".tr(namedArgs: {'n': '$n'});

  static String get challengeActive => "challenge_active".tr();

  static String get challengeWaitingTitle => "challenge_waiting_title".tr();

  static String challengeWaiting(String name) =>
      "challenge_waiting".tr(namedArgs: {'name': name});

  static String get challengeHistory => "challenge_history".tr();

  static String get challengeEmpty => "challenge_empty".tr();

  static String get challengeDuelHint => "challenge_duel_hint".tr();

  static String get challengePickOpponent => "challenge_pick_opponent".tr();

  static String get challengeSearchUsers => "challenge_search_users".tr();

  static String get challengeNoUsers => "challenge_no_users".tr();

  static String get challengeTarget => "challenge_target".tr();

  static String challengeTargetN(int n) =>
      "challenge_target_n".tr(namedArgs: {'n': '$n'});

  static String get challengeDuration => "challenge_duration".tr();

  static String challengeDurationHours(int n) =>
      "challenge_duration_hours".tr(namedArgs: {'n': '$n'});

  static String challengeDurationDays(int n) =>
      "challenge_duration_days".tr(namedArgs: {'n': '$n'});

  static String get challengeSend => "challenge_send".tr();

  static String get challengeSent => "challenge_sent".tr();

  static String get challengeAccept => "challenge_accept".tr();

  static String get challengeDecline => "challenge_decline".tr();

  static String get challengeCancel => "challenge_cancel".tr();

  static String get challengeYou => "challenge_you".tr();

  static String get challengeVs => "challenge_vs".tr();

  static String get challengeWon => "challenge_won".tr();

  static String get challengeLost => "challenge_lost".tr();

  static String get challengeDraw => "challenge_draw".tr();

  static String challengeScore(int mine, int theirs) =>
      "challenge_score".tr(namedArgs: {'mine': '$mine', 'theirs': '$theirs'});

  static String challengeProgress(int score, int target) => "challenge_progress"
      .tr(namedArgs: {'score': '$score', 'target': '$target'});

  static String challengeTimeLeft(String time) =>
      "challenge_time_left".tr(namedArgs: {'time': time});

  static String challengeTimeLeftDays(int days, int hours) =>
      "challenge_time_left_days".tr(
        namedArgs: {'days': '$days', 'hours': '$hours'},
      );

  static String challengeTimeLeftHours(int hours, int minutes) =>
      "challenge_time_left_hours".tr(
        namedArgs: {'hours': '$hours', 'minutes': '$minutes'},
      );

  static String get challengeExpired => "challenge_expired".tr();

  static String get challengeCannotSelf => "challenge_cannot_self".tr();

  static String get challengeLimit => "challenge_limit".tr();

  static String get challengeAlreadyOpen => "challenge_already_open".tr();

  static String get challengeAccepted => "challenge_accepted".tr();

  static String get challengeDeclined => "challenge_declined".tr();

  static String get challengeTileSubtitle => "challenge_tile_subtitle".tr();

  static String get challengeNotifInviteTitle =>
      "challenge_notif_invite_title".tr();

  static String challengeNotifInviteBody(String name) =>
      "challenge_notif_invite_body".tr(namedArgs: {'name': name});

  static String get challengeNotifDailyTitle =>
      "challenge_notif_daily_title".tr();

  static String challengeNotifDailyBody(String name, int target, int hours) =>
      "challenge_notif_daily_body".tr(
        namedArgs: {'name': name, 'target': '$target', 'hours': '$hours'},
      );

  static String get challengeNotifAcceptedTitle =>
      "challenge_notif_accepted_title".tr();

  static String challengeNotifAcceptedBody(String name) =>
      "challenge_notif_accepted_body".tr(namedArgs: {'name': name});

  static String get challengeNotifDeclinedTitle =>
      "challenge_notif_declined_title".tr();

  static String challengeNotifDeclinedBody(String name) =>
      "challenge_notif_declined_body".tr(namedArgs: {'name': name});

  static String get challengeNotifCancelledTitle =>
      "challenge_notif_cancelled_title".tr();

  static String challengeNotifCancelledBody(String name) =>
      "challenge_notif_cancelled_body".tr(namedArgs: {'name': name});

  static String get challengeNotifWonTitle => "challenge_notif_won_title".tr();

  static String challengeNotifWonBody(String name) =>
      "challenge_notif_won_body".tr(namedArgs: {'name': name});

  static String get challengeNotifLostTitle =>
      "challenge_notif_lost_title".tr();

  static String challengeNotifLostBody(String name) =>
      "challenge_notif_lost_body".tr(namedArgs: {'name': name});

  static String get challengeNotifDrawTitle =>
      "challenge_notif_draw_title".tr();

  static String challengeNotifDrawBody(String name) =>
      "challenge_notif_draw_body".tr(namedArgs: {'name': name});

  static String get challengeWeeklyWarrior => "challenge_weekly_warrior".tr();

  static String get challengeWeeklyWarriorDesc =>
      "challenge_weekly_warrior_desc".tr();

  static String get challengeStreakStarter => "challenge_streak_starter".tr();

  static String get challengeStreakStarterDesc =>
      "challenge_streak_starter_desc".tr();

  static String get premium => "premium".tr();

  static String get premiumTitle => "premium_title".tr();

  static String get premiumSubtitle => "premium_subtitle".tr();

  static String get premiumCardSubtitle => "premium_card_subtitle".tr();

  static String get premiumCta => "premium_cta".tr();

  static String get premiumCtaLocal => "premium_cta_local".tr();

  static String get premiumMonthly => "premium_monthly".tr();

  static String get premiumYearly => "premium_yearly".tr();

  static String get premiumBestValue => "premium_best_value".tr();

  static String get premiumChoosePlan => "premium_choose_plan".tr();

  static String get premiumPriceMonthly => "premium_price_monthly".tr();

  static String get premiumPriceYearly => "premium_price_yearly".tr();

  static String get premiumTrialNote => "premium_trial_note".tr();

  static String get premiumBadge => "premium_badge".tr();

  static String get premiumActiveTitle => "premium_active_title".tr();

  static String get premiumActiveSubtitle => "premium_active_subtitle".tr();

  static String get premiumCoreIncluded => "premium_core_included".tr();

  static String get premiumDownloadLimitTitle =>
      "premium_download_limit_title".tr();

  static String premiumDownloadLimitBody(int max) =>
      "premium_download_limit_body".tr(namedArgs: {'max': '$max'});

  static String get premiumDownloadUnlockCta =>
      "premium_download_unlock_cta".tr();

  static String get premiumOfflineUpgradeCta =>
      "premium_offline_upgrade_cta".tr();

  static String get premiumListenPlusPreview =>
      "premium_listen_plus_preview".tr();

  static String get premiumListenPlusLockedHint =>
      "premium_listen_plus_locked_hint".tr();

  static String get premiumManageClear => "premium_manage_clear".tr();

  static String get allFeaturesFree => "all_features_free".tr();

  static String get premiumBenefitAds => "premium_benefit_ads".tr();

  static String get premiumBenefitAdsDetail =>
      "premium_benefit_ads_detail".tr();

  static String get premiumBenefitDownloads => "premium_benefit_downloads".tr();

  static String get premiumBenefitDownloadsDetail =>
      "premium_benefit_downloads_detail".tr();

  static String get premiumBenefitTimer => "premium_benefit_timer".tr();

  static String get premiumBenefitTimerDetail =>
      "premium_benefit_timer_detail".tr();

  static String get premiumBenefitCreator => "premium_benefit_creator".tr();

  static String get premiumBenefitCreatorDetail =>
      "premium_benefit_creator_detail".tr();

  static String get premiumBenefitReciters => "premium_benefit_reciters".tr();

  static String get premiumBenefitRecitersDetail =>
      "premium_benefit_reciters_detail".tr();

  static String get premiumBenefitSpeed => "premium_benefit_speed".tr();

  static String get premiumBenefitSpeedDetail =>
      "premium_benefit_speed_detail".tr();

  static String get premiumBenefitBadge => "premium_benefit_badge".tr();

  static String get premiumBenefitBadgeDetail =>
      "premium_benefit_badge_detail".tr();

  static String get premiumIncluded => "premium_included".tr();

  static String premiumDailyPrice(int price) =>
      "premium_daily_price".tr(namedArgs: {'price': '$price'});

  static String get premiumSamePrice => "premium_same_price".tr();

  static String get premiumPerkAds => "premium_perk_ads".tr();

  static String get premiumPerkReciters => "premium_perk_reciters".tr();

  static String get premiumPerkOffline => "premium_perk_offline".tr();

  static String get premiumPerkStudio => "premium_perk_studio".tr();

  static String get premiumPerkTimer => "premium_perk_timer".tr();

  static String get premiumPerkSpeed => "premium_perk_speed".tr();

  static String get premiumReciterLocked => "premium_reciter_locked".tr();

  static String premiumCreatorEpisodeLimit(int max) =>
      "premium_creator_episode_limit".tr(namedArgs: {'max': '$max'});

  static String premiumCreatorArticleLimit(int max) =>
      "premium_creator_article_limit".tr(namedArgs: {'max': '$max'});

  static String get premiumCreatorRssLimit => "premium_creator_rss_limit".tr();

  static String get premiumCreatorNoteLimit =>
      "premium_creator_note_limit".tr();

  static String premiumCreatorEpisodeQuota(int used, int max) =>
      "premium_creator_episode_quota".tr(
        namedArgs: {'used': '$used', 'max': '$max'},
      );

  static String premiumCreatorArticleQuota(int used, int max) =>
      "premium_creator_article_quota".tr(
        namedArgs: {'used': '$used', 'max': '$max'},
      );

  static String get premiumDownloadLimit => "premium_download_limit".tr();

  static String offlineFreeQuota(int used, int max) =>
      "offline_free_quota".tr(namedArgs: {'used': '$used', 'max': '$max'});

  static String get storyAudioAdmin => "story_audio_admin".tr();

  static String get addStory => "add_story".tr();

  static String get editStory => "edit_story".tr();

  static String get storyText => "story_text".tr();

  static String get elevenLabsVoiceId => "elevenlabs_voice_id".tr();

  static String get generateAudio => "generate_audio".tr();

  static String get regenerateAudio => "regenerate_audio".tr();

  static String get confirmRegenerateAudio => "confirm_regenerate_audio".tr();

  static String get audioReady => "audio_ready".tr();

  static String get audioMissing => "audio_missing".tr();

  static String get noStoriesYet => "no_stories_yet".tr();

  static String get saveStory => "save_story".tr();

  static String get storySaved => "story_saved".tr();

  static String get audioGeneratedSuccessfully =>
      "audio_generated_successfully".tr();

  static String get uploadBook => "upload_book".tr();

  static String get extractingBook => "extracting_book".tr();

  static String get unsupportedBookFile => "unsupported_book_file".tr();

  static String get bookFileEmpty => "book_file_empty".tr();

  static String get bookFileTooLarge => "book_file_too_large".tr();

  static String get pdfNoText => "pdf_no_text".tr();

  static String get pdfReadFailed => "pdf_read_failed".tr();

  static String generatingAudioProgress(int current, int total) =>
      "generating_audio_progress".tr(
        namedArgs: {'current': '$current', 'total': '$total'},
      );

  static String get writerStudio => "writer_studio".tr();

  static String get writerStudioHint => "writer_studio_hint".tr();

  static String get writerStudioEmpty => "writer_studio_empty".tr();

  static String get creatorTalker => "creator_talker".tr();

  static String get creatorWriter => "creator_writer".tr();

  static String get writersEmpty => "writers_empty".tr();

  static String get writersSearchHint => "writers_search_hint".tr();

  static String get writersTabHint => "writers_tab_hint".tr();

  static String get writersFeatured => "writers_featured".tr();

  static String get writersLatest => "writers_latest".tr();

  static String get writersWrite => "writers_write".tr();

  static String get writersMine => "writers_mine".tr();

  static String get writersEditorsPick => "writers_editors_pick".tr();

  static String get writersNoResults => "writers_no_results".tr();

  static String get writersError => "writers_error".tr();

  static String get writersSortLatest => "writers_sort_latest".tr();

  static String get writersSortPopular => "writers_sort_popular".tr();

  static String get writersSortRead => "writers_sort_read".tr();

  static String writersPiecesCount(int count) => count == 1
      ? "writers_piece_count".tr(namedArgs: {'count': '$count'})
      : "writers_pieces_count".tr(namedArgs: {'count': '$count'});

  static String writersAuthorsCount(int count) => count == 1
      ? "writers_author_count".tr(namedArgs: {'count': '$count'})
      : "writers_authors_count".tr(namedArgs: {'count': '$count'});

  static String get newArticle => "new_article".tr();

  static String get editArticle => "edit_article".tr();

  static String get deleteArticle => "delete_article".tr();

  static String get confirmDeleteArticle => "confirm_delete_article".tr();

  static String get publishArticle => "publish_article".tr();

  static String get articleSaved => "article_saved".tr();

  static String get articleDeleted => "article_deleted".tr();

  static String get articleTitleHint => "article_title_hint".tr();

  static String get articleBodyHint => "article_body_hint".tr();

  static String get articleAddImage => "article_add_image".tr();

  static String get articleChangeImage => "article_change_image".tr();

  static String get articleRemoveImage => "article_remove_image".tr();

  static String get articleKindArticle => "article_kind_article".tr();

  static String get articleKindInsight => "article_kind_insight".tr();

  static String get articleKindEssay => "article_kind_essay".tr();

  static String get articleKindReflection => "article_kind_reflection".tr();

  static String get articleKindNote => "article_kind_note".tr();

  static String get podcastNoteAction => "podcast_note_action".tr();

  static String get podcastNoteTitle => "podcast_note_title".tr();

  static String get podcastNoteHint => "podcast_note_hint".tr();

  static String get podcastNoteBodyHint => "podcast_note_body_hint".tr();

  static String get shareToWriters => "share_to_writers".tr();

  static String get podcastNoteShared => "podcast_note_shared".tr();

  static String podcastNoteDefaultTitle(String podcast) =>
      "podcast_note_default_title".tr(
        namedArgs: {'podcast': podcast, 'episode': podcast},
      );

  static String articleAboutEpisode(String episode) =>
      "article_about_episode".tr(namedArgs: {'episode': episode});

  static String get playSourceEpisode => "play_source_episode".tr();

  static String get episodeUnavailable => "episode_unavailable".tr();

  static String articleWordCount(int count) =>
      "article_word_count".tr(namedArgs: {'count': '$count'});

  static String articleMinuteRead(int minutes) =>
      "article_minute_read".tr(namedArgs: {'minutes': '$minutes'});

  static String get articleCommentHint => "article_comment_hint".tr();

  static String get noArticleComments => "no_article_comments".tr();

  static String get articleCommentSent => "article_comment_sent".tr();

  static String get articleReply => "article_reply".tr();

  static String articleReplyingTo(String name) =>
      "article_replying_to".tr(namedArgs: {'name': name});

  static String get articlePerformance => "article_performance".tr();

  static String get pauseRecording => "pause_recording".tr();

  static String get resumeRecording => "resume_recording".tr();

  static String get recordingPaused => "recording_paused".tr();

  static String get saveDraft => "save_draft".tr();

  static String get draftSaved => "draft_saved".tr();

  static String get studioDrafts => "studio_drafts".tr();

  static String get noDraftsYet => "no_drafts_yet".tr();

  static String get deleteDraft => "delete_draft".tr();

  static String get talkingPointsHint => "talking_points_hint".tr();

  static String get promptHook => "prompt_hook".tr();

  static String get promptPoints => "prompt_points".tr();

  static String get promptStory => "prompt_story".tr();

  static String get promptCta => "prompt_cta".tr();

  static String get promptHookBody => "prompt_hook_body".tr();

  static String get promptPointsBody => "prompt_points_body".tr();

  static String get promptStoryBody => "prompt_story_body".tr();

  static String get promptCtaBody => "prompt_cta_body".tr();

  static String get useDraft => "use_draft".tr();

  static String get premiumFeatureLocked => "premium_feature_locked".tr();
  static String get wishlistTitle => "wishlist_title".tr();
  static String get wishlistTile => "wishlist_tile".tr();
  static String get wishlistEmpty => "wishlist_empty".tr();
  static String get wishlistSaved => "wishlist_saved".tr();
  static String get wishlistRemoved => "wishlist_removed".tr();
  static String get wishlistSave => "wishlist_save".tr();
  static String get wishlistSavedAction => "wishlist_saved_action".tr();
  static String wishlistCount(int n) =>
      "wishlist_count".tr(namedArgs: {'n': '$n'});

  static String get premiumPlaylists => "premium_playlists".tr();
  static String get premiumPlaylistsLocked => "premium_playlists_locked".tr();
  static String get premiumPlaylistsEmpty => "premium_playlists_empty".tr();
  static String get premiumPlaylistNew => "premium_playlist_new".tr();
  static String get premiumPlaylistNameHint =>
      "premium_playlist_name_hint".tr();
  static String premiumPlaylistCount(int n) =>
      "premium_playlist_count".tr(namedArgs: {'n': '$n'});
  static String get premiumPlaylistEmptyDetail =>
      "premium_playlist_empty_detail".tr();
  static String get premiumPlaylistsTile => "premium_playlists_tile".tr();
  static String get premiumListeningTools => "premium_listening_tools".tr();
  static String get premiumSkipSilence => "premium_skip_silence".tr();
  static String get premiumSkipSilenceDetail =>
      "premium_skip_silence_detail".tr();
  static String get premiumNormalize => "premium_normalize".tr();
  static String get premiumNormalizeDetail => "premium_normalize_detail".tr();
  static String get premiumCrossfade => "premium_crossfade".tr();
  static String get premiumCrossfadeDetail => "premium_crossfade_detail".tr();
  static String get premiumChapters => "premium_chapters".tr();
  static String get premiumChapterAdd => "premium_chapter_add".tr();
  static String get premiumListenerNotes => "premium_listener_notes".tr();
  static String get premiumListenerNotesHint =>
      "premium_listener_notes_hint".tr();
  static String get premiumNotesTile => "premium_notes_tile".tr();
  static String get premiumNotesEmpty => "premium_notes_empty".tr();
  static String get premiumNotesUntitled => "premium_notes_untitled".tr();
  static String get premiumNotesNeedPlayer => "premium_notes_need_player".tr();
  static String get premiumMoments => "premium_moments".tr();
  static String get premiumMomentsTile => "premium_moments_tile".tr();
  static String get premiumMomentsEmpty => "premium_moments_empty".tr();
  static String get premiumNotePin => "premium_note_pin".tr();
  static String get premiumNotePinHint => "premium_note_pin_hint".tr();
  static String get premiumNoteSaved => "premium_note_saved".tr();
  static String get premiumClipShare => "premium_clip_share".tr();
  static String get premiumSmartMix => "premium_smart_mix".tr();
  static String get premiumSmartMixDetail => "premium_smart_mix_detail".tr();
  static String get premiumSmartMixLocked => "premium_smart_mix_locked".tr();
  static String get premiumSmartMixEmpty => "premium_smart_mix_empty".tr();
  static String get premiumQuranTools => "premium_quran_tools".tr();
  static String get premiumQuranToolsLocked =>
      "premium_quran_tools_locked".tr();
  static String get premiumReciterCompare => "premium_reciter_compare".tr();
  static String get premiumReciterCompareDetail =>
      "premium_reciter_compare_detail".tr();
  static String get premiumHifz => "premium_hifz".tr();
  static String get premiumHifzDetail => "premium_hifz_detail".tr();
  static String get premiumHifzFrom => "premium_hifz_from".tr();
  static String get premiumHifzTo => "premium_hifz_to".tr();
  static String get premiumHifzHideText => "premium_hifz_hide_text".tr();
  static String get premiumHifzLoop => "premium_hifz_loop".tr();
  static String get premiumStop => "premium_stop".tr();
  static String get premiumTafsir => "premium_tafsir".tr();
  static String get premiumTafsirDetail => "premium_tafsir_detail".tr();
  static String get premiumMushafPlay => "premium_mushaf_play".tr();
  static String get premiumMushafTab => "premium_mushaf_tab".tr();
  static String get premiumTranslationTab => "premium_translation_tab".tr();
  static String premiumMushafPage(int n) =>
      "premium_mushaf_page".tr(namedArgs: {'n': '$n'});
  static String premiumMushafJuz(int n) =>
      "premium_mushaf_juz".tr(namedArgs: {'n': '$n'});
  static String get premiumMushafJump => "premium_mushaf_jump".tr();
  static String get premiumMushafTranslation =>
      "premium_mushaf_translation".tr();
  static String get premiumMushafShowTranslation =>
      "premium_mushaf_show_translation".tr();
  static String get premiumMushafPageHint => "premium_mushaf_page_hint".tr();
  static String get premiumMushafGo => "premium_mushaf_go".tr();
  static String get premiumMushafSearchSurah =>
      "premium_mushaf_search_surah".tr();
  static String get premiumMushafSajdah => "premium_mushaf_sajdah".tr();
  static String get premiumMushafCopied => "premium_mushaf_copied".tr();
  static String get premiumMushafAutoplay => "premium_mushaf_autoplay".tr();
  static String get premiumMushafTapAyah => "premium_mushaf_tap_ayah".tr();
  static String get premiumMushafSearchAyah =>
      "premium_mushaf_search_ayah".tr();
  static String get premiumMushafSearchTranslation =>
      "premium_mushaf_search_translation".tr();
  static String get premiumMushafOpen => "premium_mushaf_open".tr();
  static String get premiumQuranPack => "premium_quran_pack".tr();
  static String get premiumQuranPackDetail => "premium_quran_pack_detail".tr();
  static String premiumQuranPackDone(int n) =>
      "premium_quran_pack_done".tr(namedArgs: {'n': '$n'});
  static String get premiumClubs => "premium_clubs".tr();
  static String get premiumClubsLocked => "premium_clubs_locked".tr();
  static String get premiumClubsEmpty => "premium_clubs_empty".tr();
  static String get premiumClubsTile => "premium_clubs_tile".tr();
  static String get clubSectionYours => "club_section_yours".tr();
  static String get clubSectionDiscover => "club_section_discover".tr();
  static String get clubHomeEmpty => "club_home_empty".tr();
  static String get clubSendEpisode => "club_send_episode".tr();
  static String get clubSendNone => "club_send_none".tr();
  static String clubSendAdded(String name) =>
      "club_send_added".tr(namedArgs: {'name': name});
  static String get clubSendAlready => "club_send_already".tr();
  static String clubWeeklyGoal(int n) =>
      "club_weekly_goal".tr(namedArgs: {'n': '$n'});
  static String get clubPhoto => "club_photo".tr();
  static String get clubStatsToday => "club_stats_today".tr();
  static String get clubStatsEntered => "club_stats_entered".tr();
  static String get clubStatsListened => "club_stats_listened".tr();
  static String get clubStatsNone => "club_stats_none".tr();
  static String get premiumClubNameHint => "premium_club_name_hint".tr();
  static String get premiumClubCreate => "premium_club_create".tr();
  static String premiumClubMembers(int n) =>
      "premium_club_members".tr(namedArgs: {'n': '$n'});
  static String get premiumClubJoin => "premium_club_join".tr();
  static String get premiumClubJoined => "premium_club_joined".tr();
  static String get premiumClubLeave => "premium_club_leave".tr();
  static String get premiumClubAdmin => "premium_club_admin".tr();
  static String get premiumClubYouAdmin => "premium_club_you_admin".tr();
  static String get premiumClubListenTimes => "premium_club_listen_times".tr();
  static String get premiumClubAddTime => "premium_club_add_time".tr();
  static String get premiumClubNoTimes => "premium_club_no_times".tr();
  static String get premiumClubSuggestions => "premium_club_suggestions".tr();
  static String get premiumClubAddSuggestion =>
      "premium_club_add_suggestion".tr();
  static String get premiumClubNoSuggestions =>
      "premium_club_no_suggestions".tr();
  static String get premiumClubDelete => "premium_club_delete".tr();
  static String get premiumClubDeleteConfirm =>
      "premium_club_delete_confirm".tr();
  static String get premiumClubPickEpisode => "premium_club_pick_episode".tr();
  static String get premiumClubFromNowPlaying =>
      "premium_club_from_now_playing".tr();
  static String get premiumClubNoFavorites => "premium_club_no_favorites".tr();
  static String get premiumClubSearchEpisodes =>
      "premium_club_search_episodes".tr();
  static String get premiumClubDiscoverSearchHint =>
      "premium_club_discover_search_hint".tr();
  static String get premiumClubNoEpisodes => "premium_club_no_episodes".tr();
  static String get premiumClubSourceCatalog =>
      "premium_club_source_catalog".tr();
  static String get premiumClubTimeLabelHint =>
      "premium_club_time_label_hint".tr();
  static String get premiumClubWeekday => "premium_club_weekday".tr();
  static String get premiumClubClock => "premium_club_clock".tr();
  static String get clubInvite => "club_invite".tr();
  static String get clubInviteTile => "club_invite_tile".tr();
  static String get clubInviteEmpty => "club_invite_empty".tr();
  static String get clubInvitePickPeople => "club_invite_pick_people".tr();
  static String get clubInviteNotifTitle => "club_invite_notif_title".tr();
  static String clubInviteNotifBody(String name, String club) =>
      "club_invite_notif_body".tr(namedArgs: {'name': name, 'club': club});

  static String get clubDiscussions => "club_discussions".tr();
  static String get clubDiscussionsEmpty => "club_discussions_empty".tr();
  static String get clubDiscussionTitle => "club_discussion_title".tr();
  static String get clubDiscussionHint => "club_discussion_hint".tr();
  static String get clubDiscussionSend => "club_discussion_send".tr();
  static String get clubDiscussionSent => "club_discussion_sent".tr();
  static String clubDiscussionDefaultQuestion(String title) =>
      "club_discussion_default_question".tr(namedArgs: {'title': title});
  static String clubDiscussionNotifTitle(String club) =>
      "club_discussion_notif_title".tr(namedArgs: {'club': club});
  static String clubDiscussionNotifBody(String name, String question) =>
      "club_discussion_notif_body".tr(
        namedArgs: {'name': name, 'question': question},
      );

  static String clubListenReminderTitle(String club) =>
      "club_listen_reminder_title".tr(namedArgs: {'club': club});

  static String clubListenReminderBody(String time) =>
      "club_listen_reminder_body".tr(namedArgs: {'time': time});

  static String clubListenReminderBodyLabeled(String label, String time) =>
      "club_listen_reminder_body_labeled".tr(
        namedArgs: {'label': label, 'time': time},
      );

  static String clubListenReminderSoonTitle(String club) =>
      "club_listen_reminder_soon_title".tr(namedArgs: {'club': club});

  static String clubListenReminderSoonBody(String time) =>
      "club_listen_reminder_soon_body".tr(namedArgs: {'time': time});

  static String clubListenScheduledTitle(String club) =>
      "club_listen_scheduled_title".tr(namedArgs: {'club': club});
  static String clubInviteSent(String name) =>
      "club_invite_sent".tr(namedArgs: {'name': name});

  static String get clubInviteAll => "club_invite_all".tr();

  static String clubInviteAllConfirm(int n) =>
      "club_invite_all_confirm".tr(namedArgs: {'n': '$n'});

  static String clubInviteAllSent(int n) =>
      "club_invite_all_sent".tr(namedArgs: {'n': '$n'});

  static String clubInviteShare(String name, String url) =>
      "club_invite_share".tr(namedArgs: {'name': name, 'url': url});
  static String get dailyReciter => "daily_reciter".tr();
  static String get dailyReciterTile => "daily_reciter_tile".tr();
  static String get premiumBadges => "premium_badges".tr();
  static String get premiumBadgesLocked => "premium_badges_locked".tr();
  static String get premiumBadgeStreak30 => "premium_badge_streak_30".tr();
  static String get premiumBadgeHifz => "premium_badge_hifz".tr();
  static String get premiumBadgeTop => "premium_badge_top".tr();
  static String get premiumFeaturedCreators => "premium_featured_creators".tr();
  static String get premiumPublishOptions => "premium_publish_options".tr();
  static String get premiumPublishOptionsHint =>
      "premium_publish_options_hint".tr();
  static String get premiumSchedule => "premium_schedule".tr();
  static String get premiumScheduleNow => "premium_schedule_now".tr();
  static String get premiumAnalyticsPlus => "premium_analytics_plus".tr();
  static String get premiumAnalyticsLocked => "premium_analytics_locked".tr();
  static String premiumAnalyticsRetention(String v) =>
      "premium_analytics_retention".tr(namedArgs: {'v': v});
  static String get premiumAnalyticsComments =>
      "premium_analytics_comments".tr();
  static String get premiumAnalyticsTop => "premium_analytics_top".tr();
  static String get premiumAnalyticsDrop => "premium_analytics_drop".tr();
  static String get premiumBackup => "premium_backup".tr();
  static String premiumBackupDone(int n) =>
      "premium_backup_done".tr(namedArgs: {'n': '$n'});
  static String get premiumMixerLocked => "premium_mixer_locked".tr();
  static String get premiumStreakFreezeLocked =>
      "premium_streak_freeze_locked".tr();
  static String get premiumStreakFreezeNone =>
      "premium_streak_freeze_none".tr();
  static String premiumStreakFreezeRemaining(int n) =>
      "premium_streak_freeze_remaining".tr(namedArgs: {'n': '$n'});
  static String get premiumPlanTemplates => "premium_plan_templates".tr();
  static String get premiumPlanTemplatesLocked =>
      "premium_plan_templates_locked".tr();
  static String get premiumDriverSkip60 => "premium_driver_skip_60".tr();
  static String get premiumDriverLocked => "premium_driver_locked".tr();
  static String get premiumDuelTheme => "premium_duel_theme".tr();
  static String get premiumDuelThemeLocked => "premium_duel_theme_locked".tr();
  static String get premiumBenefitPlaylists => "premium_benefit_playlists".tr();
  static String get premiumBenefitPlaylistsDetail =>
      "premium_benefit_playlists_detail".tr();
  static String get premiumBenefitMixer => "premium_benefit_mixer".tr();
  static String get premiumBenefitMixerDetail =>
      "premium_benefit_mixer_detail".tr();
  static String get premiumBenefitListening => "premium_benefit_listening".tr();
  static String get premiumBenefitListeningDetail =>
      "premium_benefit_listening_detail".tr();
  static String get premiumBenefitQuran => "premium_benefit_quran".tr();
  static String get premiumBenefitQuranDetail =>
      "premium_benefit_quran_detail".tr();
  static String get premiumAlwaysFree => "premium_always_free".tr();
  static String get premiumAlwaysFreeDetail =>
      "premium_always_free_detail".tr();

  // UGC safety / App Store Guideline 1.2
  static String get reportPodcast => "report_podcast".tr();
  static String get reportUser => "report_user".tr();
  static String get blockUser => "block_user".tr();
  static String get unblockUser => "unblock_user".tr();
  static String get blockedUsers => "blocked_users".tr();
  static String get blockedUsersEmpty => "blocked_users_empty".tr();
  static String blockUserConfirmMessage(String name) =>
      "block_user_confirm_message".tr(namedArgs: {'name': name});
  static String get userBlockedSuccess => "user_blocked_success".tr();
  static String get userUnblockedSuccess => "user_unblocked_success".tr();
  static String get cannotBlockYourself => "cannot_block_yourself".tr();
  static String get cannotReportOwnContent => "cannot_report_own_content".tr();
  static String get loginRequiredForAction => "login_required_for_action".tr();
  static String get reportSheetHint => "report_sheet_hint".tr();
  static String get reportDetailsOptional => "report_details_optional".tr();
  static String get reportDetailsHint => "report_details_hint".tr();
  static String get submitReport => "submit_report".tr();
  static String get reportSubmittedSuccess => "report_submitted_success".tr();
  static String get reportAlreadySubmitted => "report_already_submitted".tr();
  static String get reportSelectReason => "report_select_reason".tr();
  static String get reportReasonInappropriate =>
      "report_reason_inappropriate".tr();
  static String get reportReasonHarassment => "report_reason_harassment".tr();
  static String get reportReasonHateSpeech => "report_reason_hate_speech".tr();
  static String get reportReasonViolence => "report_reason_violence".tr();
  static String get reportReasonSexual => "report_reason_sexual".tr();
  static String get reportReasonCopyright => "report_reason_copyright".tr();
  static String get reportReasonSpam => "report_reason_spam".tr();
  static String get reportReasonOther => "report_reason_other".tr();
  static String get communityGuidelines => "community_guidelines".tr();
  static String get communityGuidelinesIntro =>
      "community_guidelines_intro".tr();
  static String get guidelineOwnContent => "guideline_own_content".tr();
  static String get guidelineNoIllegal => "guideline_no_illegal".tr();
  static String get guidelineNoHate => "guideline_no_hate".tr();
  static String get guidelineNoHarassment => "guideline_no_harassment".tr();
  static String get guidelineNoSexualExploitation =>
      "guideline_no_sexual_exploitation".tr();
  static String get guidelineNoSpam => "guideline_no_spam".tr();
  static String get guidelineReportAbuse => "guideline_report_abuse".tr();
  static String get acceptGuidelinesBeforePublish =>
      "accept_guidelines_before_publish".tr();
  static String get reviewGuidelines => "review_guidelines".tr();
  static String get acceptGuidelines => "accept_guidelines".tr();
  static String get contactDeveloper => "contact_developer".tr();
  static String get contactDeveloperHint => "contact_developer_hint".tr();
  static String get contactEmail => "contact_email".tr();
  static String get contactPage => "contact_page".tr();
  static String get viewFullGuidelines => "view_full_guidelines".tr();
  static String get safetyAndPrivacy => "safety_and_privacy".tr();
  static String get contentSafety => "content_safety".tr();
  static String get deleteAccountFullMessage =>
      "delete_account_full_message".tr();
  static String get deletingAccount => "deleting_account".tr();
  static String get accountDeletionFailed => "account_deletion_failed".tr();
  static String get user => "user_label".tr();
}
