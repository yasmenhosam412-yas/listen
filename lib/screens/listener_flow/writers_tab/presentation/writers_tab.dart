import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/monetization/creator_access.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/nav_shape.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/talker_flow/writer_tab/data/article.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/controller/articles_cubit.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/pages/article_editor_page.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/pages/article_reader_page.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/widgets/article_card.dart';

class WritersTab extends StatelessWidget {
  const WritersTab({super.key, this.openArticleId});

  final String? openArticleId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ArticlesCubit()..loadPublished(),
      child: _WritersTabBody(openArticleId: openArticleId),
    );
  }
}

class _WritersTabBody extends StatefulWidget {
  const _WritersTabBody({this.openArticleId});

  final String? openArticleId;

  @override
  State<_WritersTabBody> createState() => _WritersTabBodyState();
}

class _WritersTabBodyState extends State<_WritersTabBody> {
  String _query = '';
  bool _openedDeepLink = false;
  bool _openingEditor = false;

  Future<void> _openNewArticle() async {
    if (_openingEditor) return;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) {
      Toasts.displayToast(AppTexts.pleaseLoginFirst);
      return;
    }

    final cubit = context.read<ArticlesCubit>();
    final premium = CreatorAccess.isPremium(context);

    setState(() => _openingEditor = true);
    try {
      final count = premium ? 0 : await cubit.countMine(uid);
      if (!mounted) return;
      if (!CreatorAccess.guardArticle(context, articleCount: count)) return;
      await ArticleEditorPage.open(context);
    } finally {
      if (mounted) setState(() => _openingEditor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad =
        ListenerBottomNavBar.clearance(MediaQuery.paddingOf(context).bottom);

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppTexts.discover.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.6,
                    color: HomePageTheme.inkMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        AppTexts.navWriters,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                    ),
                    Material(
                      color: HomePageTheme.inkPrimary,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: _openingEditor ? null : _openNewArticle,
                        borderRadius: BorderRadius.circular(14),
                        child: Tooltip(
                          message: AppTexts.newArticle,
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: _openingEditor
                                ? Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: HomePageTheme.canvas,
                                    ),
                                  )
                                : Icon(
                                    Icons.add_rounded,
                                    color: HomePageTheme.canvas,
                                    size: 24,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  AppTexts.writersTabHint,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: HomePageTheme.inkMuted,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (value) => setState(() => _query = value.trim()),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: HomePageTheme.inkPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: AppTexts.writersSearchHint,
                    hintStyle: TextStyle(
                      color: HomePageTheme.inkPrimary.withValues(alpha: 0.45),
                      fontSize: 14,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: HomePageTheme.inkPrimary.withValues(alpha: 0.5),
                      size: 22,
                    ),
                    filled: true,
                    fillColor: HomePageTheme.surface,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: HomePageTheme.hairline),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: HomePageTheme.inkPrimary,
                        width: 1.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: BlocConsumer<ArticlesCubit, ArticlesState>(
              listenWhen: (prev, curr) =>
                  prev.requestState != curr.requestState ||
                  prev.articles != curr.articles ||
                  prev.error != curr.error ||
                  prev.successMessage != curr.successMessage,
              listener: (context, state) {
                if (state.error != null && state.error!.isNotEmpty) {
                  Toasts.displayToast(state.error!);
                }
                if (state.successMessage != null &&
                    state.successMessage!.isNotEmpty) {
                  Toasts.displayToast(state.successMessage!);
                }
                _maybeOpenDeepLink(context, state);
              },
              builder: (context, state) {
                if (state.requestState == RequestState.loading &&
                    state.articles.isEmpty) {
                  return Center(
                    child: CircularProgressIndicator(
                      color: HomePageTheme.inkPrimary,
                    ),
                  );
                }

                final articles = _filtered(state.articles);
                if (articles.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.menu_book_outlined,
                            size: 48,
                            color: HomePageTheme.inkMuted,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            AppTexts.writersEmpty,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: HomePageTheme.inkPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed:
                                _openingEditor ? null : _openNewArticle,
                            style: FilledButton.styleFrom(
                              backgroundColor: HomePageTheme.inkPrimary,
                              foregroundColor: HomePageTheme.canvas,
                            ),
                            icon: const Icon(Icons.edit_rounded, size: 18),
                            label: Text(AppTexts.newArticle),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  color: HomePageTheme.inkPrimary,
                  backgroundColor: HomePageTheme.surface,
                  onRefresh: () => context.read<ArticlesCubit>().refresh(),
                  child: ListView.separated(
                    padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPad),
                    itemCount: articles.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final article = articles[index];
                      final uid = FirebaseAuth.instance.currentUser?.uid;
                      final mine = uid != null && uid == article.authorId;
                      return ArticleCard(
                        article: article,
                        onTap: () => ArticleReaderPage.open(context, article),
                        onLike: () => ArticleInteractions.like(context, article),
                        onComment: () =>
                            ArticleInteractions.comment(context, article),
                        onEdit: mine
                            ? () => ArticleEditorPage.open(
                                  context,
                                  article: article,
                                )
                            : null,
                        onDelete: mine
                            ? () => _confirmDelete(article)
                            : null,
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(Article article) async {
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
    if (confirmed != true || !mounted) return;
    await context.read<ArticlesCubit>().delete(article);
  }

  void _maybeOpenDeepLink(BuildContext context, ArticlesState state) {
    final id = widget.openArticleId?.trim() ?? '';
    if (_openedDeepLink || id.isEmpty) return;
    if (state.requestState == RequestState.loading && state.articles.isEmpty) {
      return;
    }
    Article? match;
    for (final article in state.articles) {
      if (article.id == id) {
        match = article;
        break;
      }
    }
    if (match == null) return;
    _openedDeepLink = true;
    final article = match;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      ArticleReaderPage.open(context, article);
    });
  }

  List<Article> _filtered(List<Article> articles) {
    if (_query.isEmpty) return articles;
    final q = _query.toLowerCase();
    return articles
        .where(
          (article) =>
              article.title.toLowerCase().contains(q) ||
              article.body.toLowerCase().contains(q) ||
              article.authorName.toLowerCase().contains(q) ||
              article.sourceEpisodeTitle.toLowerCase().contains(q) ||
              Article.kindLabel(article.kind).toLowerCase().contains(q),
        )
        .toList();
  }
}
