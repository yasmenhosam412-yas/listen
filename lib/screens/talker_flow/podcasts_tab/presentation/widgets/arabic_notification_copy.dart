import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';

/// Arabic-only push copy templates for episode announcements.
class ArabicNotificationSuggestion {
  const ArabicNotificationSuggestion({
    required this.id,
    required this.label,
    required this.titleTemplate,
    required this.bodyTemplate,
  });

  final String id;
  final String label;
  final String titleTemplate;
  final String bodyTemplate;

  String title({required String podcast, required String episode}) =>
      titleTemplate
          .replaceAll('{podcast}', podcast)
          .replaceAll('{episode}', episode);

  String body({required String podcast, required String episode}) =>
      bodyTemplate
          .replaceAll('{podcast}', podcast)
          .replaceAll('{episode}', episode);
}

/// Curated Arabic notification wording for talkers to pick from.
const arabicNotificationSuggestions = <ArabicNotificationSuggestion>[
  ArabicNotificationSuggestion(
    id: 'fresh',
    label: 'حلقة جديدة',
    titleTemplate: 'حلقة جديدة من {podcast}',
    bodyTemplate: 'استمع الآن إلى «{episode}»',
  ),
  ArabicNotificationSuggestion(
    id: 'dont_miss',
    label: 'لا تفوّت',
    titleTemplate: 'لا تفوّت هذه الحلقة!',
    bodyTemplate: '{podcast} نشر «{episode}» — اضغط للاستماع',
  ),
  ArabicNotificationSuggestion(
    id: 'listen_time',
    label: 'وقت الاستماع',
    titleTemplate: 'وقت الاستماع 🎧',
    bodyTemplate: 'حلقة جديدة بانتظارك: {episode}',
  ),
  ArabicNotificationSuggestion(
    id: 'today_pick',
    label: 'توصية اليوم',
    titleTemplate: 'توصية اليوم من {podcast}',
    bodyTemplate: 'نرشّح لك «{episode}» — لن تندم',
  ),
  ArabicNotificationSuggestion(
    id: 'from_heart',
    label: 'من القلب',
    titleTemplate: 'من قلب البودكاست',
    bodyTemplate: '«{episode}» — حلقة تستحق دقائقك',
  ),
  ArabicNotificationSuggestion(
    id: 'rawi_new',
    label: 'جديد على راوي',
    titleTemplate: 'جديد على راوي',
    bodyTemplate: '{podcast}: {episode}',
  ),
  ArabicNotificationSuggestion(
    id: 'before_all',
    label: 'قبل الجميع',
    titleTemplate: 'استمع قبل الجميع',
    bodyTemplate: 'صدرت للتو حلقة «{episode}»',
  ),
  ArabicNotificationSuggestion(
    id: 'story_lovers',
    label: 'لعشّاق الصوت',
    titleTemplate: 'لمحبي القصص والصوت',
    bodyTemplate: 'حلقة جديدة من {podcast} جاهزة الآن',
  ),
  ArabicNotificationSuggestion(
    id: 'quick_listen',
    label: 'استماع سريع',
    titleTemplate: 'هل لديك دقائق؟',
    bodyTemplate: 'ابدأ «{episode}» الآن من {podcast}',
  ),
  ArabicNotificationSuggestion(
    id: 'comeback',
    label: 'عودة قوية',
    titleTemplate: '{podcast} عاد بقوة',
    bodyTemplate: 'حلقة جديدة: {episode}',
  ),
  ArabicNotificationSuggestion(
    id: 'must_hear',
    label: 'يجب سماعها',
    titleTemplate: 'حلقة يجب أن تسمعها',
    bodyTemplate: '«{episode}» من {podcast}',
  ),
  ArabicNotificationSuggestion(
    id: 'evening',
    label: 'لأمسيتك',
    titleTemplate: 'رفقة مثالية لأمسيتك',
    bodyTemplate: 'استرخِ مع «{episode}»',
  ),
];

List<ArabicNotificationSuggestion> arabicCopyForEpisode({
  required String podcastName,
  required PodcastEpisodePublishModel episode,
}) {
  // All templates work for any episode; return full curated list.
  return arabicNotificationSuggestions;
}
