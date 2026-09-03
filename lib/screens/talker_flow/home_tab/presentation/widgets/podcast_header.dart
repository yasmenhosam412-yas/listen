import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/talker_flow/core/talker_chrome.dart';

class PodcastHeader extends StatelessWidget {
  final bool hasPodcast;
  final bool isEditing;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onCancelEdit;

  const PodcastHeader({
    super.key,
    required this.hasPodcast,
    this.isEditing = false,
    required this.onEdit,
    required this.onDelete,
    this.onCancelEdit,
  });

  String get _title {
    if (isEditing) return AppTexts.updateChannel;
    if (hasPodcast) return AppTexts.publishPodcastEpisode;
    return AppTexts.createChannel;
  }

  @override
  Widget build(BuildContext context) {
    return TalkerPageHeader(
      icon: hasPodcast || isEditing
          ? Icons.mic_rounded
          : Icons.podcasts_rounded,
      title: _title,
      subtitle: AppTexts.appNameStudio,
      leading: isEditing
          ? TalkerIconButton(
              icon: Icons.arrow_back_rounded,
              onTap: onCancelEdit ?? () {},
            )
          : null,
      actions: [
        if (hasPodcast && !isEditing) ...[
          TalkerIconButton(
            icon: Icons.edit_note_rounded,
            onTap: onEdit,
          ),
          TalkerIconButton(
            icon: Icons.delete_outline_rounded,
            color: const Color(0xFFC44536),
            onTap: onDelete,
          ),
        ],
      ],
    );
  }
}
