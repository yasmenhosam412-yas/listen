import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/talker_flow/writer_tab/data/article.dart';

void openArticleSourceEpisode(BuildContext context, Article article) {
  final id = article.sourceEpisodeId.trim();
  if (id.isEmpty) {
    Toasts.displayToast(AppTexts.episodeUnavailable);
    return;
  }
  context.go('${Routes.listenerHome}?episodeId=$id');
}
