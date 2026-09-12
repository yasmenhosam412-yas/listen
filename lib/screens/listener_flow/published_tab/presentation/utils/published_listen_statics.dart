import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/core/utils/enums.dart';

/// Talker-published episode (audio or YouTube) that should bump channel stats.
bool isPublishedListenEpisode(EpisodeModel episode) {
  final uuid = episode.uuid.trim();
  final publisherId = (episode.userId ?? '').trim();
  if (uuid.isEmpty || publisherId.isEmpty) return false;
  if (episode.isRssPlaceholder || episode.isRssFeedEpisode) return false;

  final source = (episode.source ?? '').trim().toLowerCase();
  if (source == 'rss') return false;
  if (source == 'published') return true;
  if (source.contains('youtube')) return true;
  if (episode.contentType == ContentType.youtube) return true;
  if (episode.contentType == ContentType.video) return true;
  // Restored / deeplinked talker episodes may omit source.
  if (source.isEmpty && episode.contentType != ContentType.rss) return true;
  return false;
}

/// Like / comment UI: only real Published (or talker YouTube/video) episodes.
/// Never for RSS, club, plan, or other library content.
bool showsPublishedSocialActions(EpisodeModel episode) {
  final uuid = episode.uuid.trim();
  final publisherId = (episode.userId ?? '').trim();
  if (uuid.isEmpty || publisherId.isEmpty) return false;
  if (episode.isRssPlaceholder || episode.isRssFeedEpisode) return false;

  final source = (episode.source ?? '').trim().toLowerCase();
  if (source == 'rss' || source == 'club') return false;
  if (source == 'published') return true;
  if (source.contains('youtube')) return true;
  if (episode.contentType == ContentType.youtube) return true;
  if (episode.contentType == ContentType.video) return true;
  return false;
}

/// Increments listeners/views once per viewer (server-side dedupe).
void recordPublishedListenView(
  BuildContext context,
  EpisodeModel episode,
) {
  if (!isPublishedListenEpisode(episode)) return;
  final viewerId = (FirebaseAuth.instance.currentUser?.uid ?? '').trim();
  if (viewerId.isEmpty) return;

  PublishBloc? bloc;
  try {
    bloc = context.read<PublishBloc>();
  } catch (_) {
    return;
  }

  bloc.add(
    StaticsEvent(
      userId: episode.userId!.trim(),
      uuid: episode.uuid.trim(),
      field: 'view',
      userID: viewerId,
      episode: episode,
    ),
  );
}
