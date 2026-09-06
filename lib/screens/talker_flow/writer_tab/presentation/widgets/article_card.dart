import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/talker_flow/writer_tab/data/article.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/controller/articles_cubit.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/open_source_episode.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/widgets/article_comments_sheet.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/widgets/article_image.dart';

class ArticleCard extends StatelessWidget {
  const ArticleCard({
    super.key,
    required this.article,
    required this.onTap,
    this.onLike,
    this.onComment,
    this.onEdit,
    this.onDelete,
    this.showInteractions = true,
  });

  final Article article;
  final VoidCallback onTap;
  final VoidCallback? onLike;
  final VoidCallback? onComment;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool showInteractions;

  @override
  Widget build(BuildContext context) {
    final date = article.updatedAt ?? article.createdAt;
    final dateLabel = date == null
        ? ''
        : DateFormat.MMMd(Localizations.localeOf(context).toString())
            .format(date);

    return Material(
      color: HomePageTheme.surface,
      borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
          border: Border.all(color: HomePageTheme.hairline),
          boxShadow: HomePageTheme.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(HomePageTheme.radiusLg),
                bottom: showInteractions
                    ? Radius.zero
                    : Radius.circular(HomePageTheme.radiusLg),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (article.hasImage)
                    ArticleCover(
                      url: article.imageUrl,
                      height: 168,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(HomePageTheme.radiusLg),
                      ),
                    ),
                  Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  showInteractions ? 8 : 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: HomePageTheme.surfaceMuted,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            Article.kindLabel(article.kind),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: HomePageTheme.inkPrimary,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (onEdit != null || onDelete != null)
                          PopupMenuButton<String>(
                            icon: Icon(
                              Icons.more_horiz_rounded,
                              color: HomePageTheme.inkMuted,
                            ),
                            onSelected: (value) {
                              if (value == 'edit') onEdit?.call();
                              if (value == 'delete') onDelete?.call();
                            },
                            itemBuilder: (_) => [
                              if (onEdit != null)
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text(AppTexts.editArticle),
                                ),
                              if (onDelete != null)
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text(AppTexts.deleteArticle),
                                ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      article.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textDirection: article.textDirection,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        height: 1.3,
                        color: HomePageTheme.inkPrimary,
                      ),
                    ),
                    if (article.excerpt.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        article.excerpt,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        textDirection: article.textDirection,
                        style: TextStyle(
                          color: HomePageTheme.inkMuted,
                          height: 1.45,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      [
                        if (article.authorName.trim().isNotEmpty)
                          article.authorName.trim(),
                        if (dateLabel.isNotEmpty) dateLabel,
                        AppTexts.articleMinuteRead(article.minuteRead),
                      ].join(' · '),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: HomePageTheme.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
                ],
              ),
            ),
            if (article.hasSourceEpisode)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: _SourceEpisodeLink(article: article),
              ),
            if (showInteractions)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
                child: ArticleInteractions(
                  article: article,
                  onLike: onLike,
                  onComment: onComment,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ArticleInteractions extends StatelessWidget {
  const ArticleInteractions({
    super.key,
    required this.article,
    this.onLike,
    this.onComment,
    this.compact = true,
  });

  final Article article;
  final VoidCallback? onLike;
  final VoidCallback? onComment;
  final bool compact;

  static Future<void> like(BuildContext context, Article article) async {
    final liked = await context.read<ArticlesCubit>().toggleLike(
          article,
          actorName: _actorName(context),
        );
    if (!context.mounted) return;
    if (liked == null) {
      Toasts.displayToast(AppTexts.pleaseLoginFirst);
    } else if (liked) {
      Toasts.displayToast(AppTexts.likeSent);
    } else {
      Toasts.displayToast(AppTexts.likeRemoved);
    }
  }

  static Future<void> comment(BuildContext context, Article article) {
    return ArticleCommentsSheet.open(context, article);
  }

  static String _actorName(BuildContext context) {
    try {
      final fromProfile =
          context.read<ProfileBloc>().state.userModel?.username.trim();
      if (fromProfile != null && fromProfile.isNotEmpty) return fromProfile;
    } catch (_) {}
    final user = FirebaseAuth.instance.currentUser;
    final dn = user?.displayName?.trim();
    if (dn != null && dn.isNotEmpty) return dn;
    final email = user?.email?.trim() ?? '';
    if (email.contains('@')) {
      final local = email.split('@').first.trim();
      if (local.isNotEmpty) return local;
    }
    return 'User';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _InteractionChip(
          icon: article.likedByMe
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          label: '${article.likesCount}',
          color: article.likedByMe ? AppColors.redBlood : null,
          onTap: onLike,
          compact: compact,
        ),
        const SizedBox(width: 8),
        _InteractionChip(
          icon: article.commentedByMe
              ? Icons.chat_bubble_rounded
              : Icons.chat_bubble_outline_rounded,
          label: '${article.commentsCount}',
          color: article.commentedByMe ? AppColors.primary2 : null,
          onTap: onComment,
          compact: compact,
        ),
        const SizedBox(width: 8),
        _InteractionChip(
          icon: Icons.remove_red_eye_outlined,
          label: '${article.viewsCount}',
          compact: compact,
        ),
      ],
    );
  }
}

class _InteractionChip extends StatelessWidget {
  const _InteractionChip({
    required this.icon,
    required this.label,
    this.onTap,
    this.color,
    this.compact = true,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color? color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? HomePageTheme.inkPrimary.withValues(alpha: 0.45);

    return Material(
      color: HomePageTheme.canvas,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 12,
            vertical: compact ? 5 : 8,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: compact ? 14 : 18, color: tint),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: compact ? 11 : 13,
                  fontWeight: FontWeight.w700,
                  color: tint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SourceEpisodeLink extends StatelessWidget {
  const _SourceEpisodeLink({required this.article});

  final Article article;

  @override
  Widget build(BuildContext context) {
    final title = article.sourceEpisodeTitle.trim();
    final label = title.isEmpty ? AppTexts.playSourceEpisode : title;
    final canOpen = article.canOpenSourceEpisode;

    return Material(
      color: HomePageTheme.surfaceMuted,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: canOpen
            ? () => openArticleSourceEpisode(context, article)
            : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Icon(
                canOpen
                    ? Icons.play_circle_fill_rounded
                    : Icons.graphic_eq_rounded,
                size: 18,
                color: canOpen
                    ? HomePageTheme.accentDeep
                    : HomePageTheme.inkMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: canOpen
                        ? HomePageTheme.inkPrimary
                        : HomePageTheme.inkMuted,
                  ),
                ),
              ),
              if (canOpen && title.isNotEmpty)
                Text(
                  AppTexts.playSourceEpisode,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: HomePageTheme.accentDeep,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
