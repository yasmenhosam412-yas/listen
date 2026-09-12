import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/talker_flow/writer_tab/data/article.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/controller/articles_cubit.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/pages/article_editor_page.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/open_source_episode.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/widgets/article_card.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/widgets/article_image.dart';

class ArticleReaderPage extends StatefulWidget {
  const ArticleReaderPage({super.key, required this.article});

  final Article article;

  static Future<void> open(BuildContext context, Article article) {
    final cubit = context.read<ArticlesCubit>();
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: ArticleReaderPage(article: article),
        ),
      ),
    );
  }

  @override
  State<ArticleReaderPage> createState() => _ArticleReaderPageState();
}

class _ArticleReaderPageState extends State<ArticleReaderPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ArticlesCubit>().recordView(widget.article.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ArticlesCubit, ArticlesState>(
      builder: (context, state) {
        Article latest = widget.article;
        for (final item in state.articles) {
          if (item.id == widget.article.id) {
            latest = item;
            break;
          }
        }
        return _ReaderScaffold(article: latest);
      },
    );
  }
}

class _ReaderScaffold extends StatelessWidget {
  const _ReaderScaffold({required this.article});

  final Article article;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final canEdit = uid != null && uid == article.authorId;
    final date = article.updatedAt ?? article.createdAt;
    final dateLabel = date == null
        ? ''
        : DateFormat.yMMMd(Localizations.localeOf(context).toString())
            .format(date);

    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        appBar: AppBar(
          backgroundColor: HomePageTheme.canvas,
          elevation: 0,
          scrolledUnderElevation: 0,
          iconTheme: IconThemeData(color: HomePageTheme.inkPrimary),
          actions: [
            if (canEdit)
              IconButton(
                tooltip: AppTexts.editArticle,
                onPressed: () =>
                    ArticleEditorPage.open(context, article: article),
                icon: Icon(
                  Icons.edit_outlined,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
            if (canEdit)
              IconButton(
                tooltip: AppTexts.deleteArticle,
                onPressed: () => _confirmDelete(context, article),
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 40),
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Container(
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
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: HomePageTheme.inkPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              article.title,
              textDirection: article.textDirection,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                height: 1.25,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 12),
            if (article.hasImage) ...[
              ArticleCover(url: article.imageUrl, height: 220),
              const SizedBox(height: 16),
            ],
            if (article.hasSourceEpisode)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Material(
                  color: HomePageTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    onTap: article.canOpenSourceEpisode
                        ? () => openArticleSourceEpisode(context, article)
                        : null,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: HomePageTheme.hairline),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            article.canOpenSourceEpisode
                                ? Icons.play_circle_fill_rounded
                                : Icons.graphic_eq_rounded,
                            color: article.canOpenSourceEpisode
                                ? HomePageTheme.accentDeep
                                : HomePageTheme.inkMuted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              article.sourceEpisodeTitle.trim().isEmpty
                                  ? AppTexts.playSourceEpisode
                                  : article.sourceEpisodeTitle.trim(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: HomePageTheme.inkPrimary,
                              ),
                            ),
                          ),
                          if (article.canOpenSourceEpisode &&
                              article.sourceEpisodeTitle.trim().isNotEmpty)
                            Text(
                              AppTexts.playSourceEpisode,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: HomePageTheme.accentDeep,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Text(
              [
                if (article.authorName.trim().isNotEmpty)
                  article.authorName.trim(),
                if (dateLabel.isNotEmpty) dateLabel,
                AppTexts.articleMinuteRead(article.minuteRead),
                '${article.viewsCount} ${AppTexts.views}',
              ].join(' · '),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: HomePageTheme.inkMuted,
              ),
            ),
            const SizedBox(height: 16),
            ArticleInteractions(
              article: article,
              compact: false,
              onLike: () => ArticleInteractions.like(context, article),
              onComment: () => ArticleInteractions.comment(context, article),
            ),
            const SizedBox(height: 18),
            Divider(color: HomePageTheme.hairline),
            const SizedBox(height: 18),
            Text(
              article.body,
              textDirection: article.textDirection,
              style: TextStyle(
                fontSize: 17,
                height: 1.7,
                color: HomePageTheme.inkPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Article article) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: HomePageTheme.surface,
        title: Text(AppTexts.deleteArticle),
        content: Text(AppTexts.confirmDeleteArticle),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppTexts.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: HomePageTheme.inkPrimary,
              foregroundColor: HomePageTheme.canvas,
            ),
            child: Text(AppTexts.yes),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final deleted = await context.read<ArticlesCubit>().delete(article);
    if (!context.mounted) return;
    if (deleted) Navigator.of(context).pop();
  }
}
