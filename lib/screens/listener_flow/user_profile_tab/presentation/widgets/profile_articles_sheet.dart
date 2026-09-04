import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/monetization/creator_access.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/talker_flow/writer_tab/data/article.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/controller/articles_cubit.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/pages/article_editor_page.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/pages/article_reader_page.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/widgets/article_card.dart';

Future<void> showProfileArticlesSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: HomePageTheme.canvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      final height = MediaQuery.sizeOf(sheetContext).height;
      return SizedBox(
        height: height,
        child: BlocProvider(
          create: (_) {
            final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
            return ArticlesCubit()..loadMine(uid);
          },
          child: const _ProfileArticlesSheet(),
        ),
      );
    },
  );
}

class _ProfileArticlesSheet extends StatelessWidget {
  const _ProfileArticlesSheet();

  Future<void> _openNew(BuildContext context) async {
    final cubit = context.read<ArticlesCubit>();
    final premium = CreatorAccess.isPremium(context);
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) {
      Toasts.displayToast(AppTexts.pleaseLoginFirst);
      return;
    }
    final count = premium ? 0 : await cubit.countMine(uid);
    if (!context.mounted) return;
    if (!CreatorAccess.guardArticle(context, articleCount: count)) return;
    await ArticleEditorPage.open(context);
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

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        appBar: AppBar(
          backgroundColor: HomePageTheme.canvas,
          elevation: 0,
          scrolledUnderElevation: 0,
          iconTheme: IconThemeData(color: HomePageTheme.inkPrimary),
          title: Text(
            AppTexts.profileMyArticles,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          actions: [
            IconButton(
              tooltip: AppTexts.newArticle,
              onPressed: () => _openNew(context),
              icon: Icon(Icons.add_rounded, color: HomePageTheme.inkPrimary),
            ),
          ],
        ),
        body: BlocConsumer<ArticlesCubit, ArticlesState>(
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
              return Padding(
                padding: const EdgeInsets.all(32),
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
                      AppTexts.profileMyArticlesEmpty,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: HomePageTheme.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => _openNew(context),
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
            return RefreshIndicator(
              color: HomePageTheme.inkPrimary,
              backgroundColor: HomePageTheme.surface,
              onRefresh: () => context.read<ArticlesCubit>().refresh(),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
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
    );
  }
}
