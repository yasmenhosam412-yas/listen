import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/monetization/creator_access.dart';
import 'package:liste/core/monetization/monetization_config.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/talker_flow/core/talker_chrome.dart';
import 'package:liste/screens/talker_flow/core/talker_nav.dart';
import 'package:liste/screens/talker_flow/writer_tab/data/article.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/controller/articles_cubit.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/pages/article_editor_page.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/pages/article_reader_page.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/widgets/article_card.dart';

class WriterStudioTab extends StatelessWidget {
  const WriterStudioTab({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return BlocProvider(
      create: (_) => ArticlesCubit()..loadMine(uid),
      child: const _WriterStudioBody(),
    );
  }
}

class _WriterStudioBody extends StatelessWidget {
  const _WriterStudioBody();

  void _openNewArticle(BuildContext context, int articleCount) {
    if (!CreatorAccess.guardArticle(context, articleCount: articleCount)) {
      return;
    }
    ArticleEditorPage.open(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad =
        TalkerBottomNavBar.clearance(MediaQuery.paddingOf(context).bottom);
    final premium = context.watch<PremiumCubit>().state.isPremium;
    final articleCount = context.watch<ArticlesCubit>().state.articles.length;

    return Column(
      children: [
        TalkerPageHeader(
          icon: Icons.edit_note_rounded,
          title: AppTexts.writerStudio,
          subtitle: AppTexts.writerStudioHint,
          actions: [
            TalkerIconButton(
              icon: Icons.add_rounded,
              tooltip: AppTexts.newArticle,
              onTap: () => _openNewArticle(context, articleCount),
            ),
          ],
        ),
        if (!premium)
          TalkerQuotaBanner(
            label: AppTexts.premiumCreatorArticleQuota(
              articleCount,
              MonetizationConfig.freeCreatorArticleLimit,
            ),
            onTap: () => CreatorAccess.openPaywall(context),
          ),
        Expanded(
          child: BlocConsumer<ArticlesCubit, ArticlesState>(
            listenWhen: (prev, curr) =>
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
              if (state.articles.isEmpty) {
                return _EmptyStudio(
                  bottomPad: bottomPad,
                  onWrite: () => _openNewArticle(context, 0),
                );
              }
              return RefreshIndicator(
                color: HomePageTheme.inkPrimary,
                backgroundColor: HomePageTheme.surface,
                onRefresh: () => context.read<ArticlesCubit>().refresh(),
                child: ListView.separated(
                  padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPad),
                  itemCount: state.articles.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final article = state.articles[index];
                    return ArticleCard(
                      article: article,
                      onTap: () => ArticleReaderPage.open(context, article),
                      onLike: () => ArticleInteractions.like(context, article),
                      onComment: () =>
                          ArticleInteractions.comment(context, article),
                      onEdit: () =>
                          ArticleEditorPage.open(context, article: article),
                      onDelete: () => _confirmDelete(context, article),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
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
    await context.read<ArticlesCubit>().delete(article);
  }
}

class _EmptyStudio extends StatelessWidget {
  const _EmptyStudio({required this.bottomPad, required this.onWrite});

  final double bottomPad;
  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(32, 24, 32, bottomPad),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.menu_book_outlined,
            size: 48,
            color: HomePageTheme.inkMuted,
          ),
          const SizedBox(height: 16),
          Text(
            AppTexts.writerStudioEmpty,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onWrite,
            style: FilledButton.styleFrom(
              backgroundColor: HomePageTheme.inkPrimary,
              foregroundColor: HomePageTheme.canvas,
            ),
            icon: const Icon(Icons.edit_rounded, size: 18),
            label: Text(AppTexts.newArticle),
          ),
        ],
      ),
    );
  }
}
