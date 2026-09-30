import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:liste/core/monetization/creator_access.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/nav_shape.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/writers_tab/data/egyptian_suggested_topics.dart';
import 'package:liste/screens/talker_flow/writer_tab/data/article.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/controller/articles_cubit.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/pages/article_editor_page.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/pages/article_reader_page.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/open_source_episode.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/widgets/article_card.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/widgets/article_image.dart';

enum _WritersSort { latest, popular, mostRead }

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
  final _search = TextEditingController();
  String _query = '';
  ArticleKind? _kind;
  _WritersSort _sort = _WritersSort.latest;
  bool _mineOnly = false;
  bool _openedDeepLink = false;
  bool _openingEditor = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openNewArticle({String? topic}) async {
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
      await ArticleEditorPage.open(context, initialTitle: topic);
    } finally {
      if (mounted) setState(() => _openingEditor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = ListenerBottomNavBar.clearance(
      MediaQuery.paddingOf(context).bottom,
    );

    return SafeArea(
      bottom: false,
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
          final filtered = _filtered(state.articles);
          final featured = _featuredOf(filtered);
          final feed = featured == null
              ? filtered
              : filtered.where((a) => a.id != featured.id).toList();

          return RefreshIndicator(
            color: HomePageTheme.inkPrimary,
            backgroundColor: HomePageTheme.surface,
            onRefresh: () => context.read<ArticlesCubit>().refresh(),
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverToBoxAdapter(
                  child: _WritersHeader(
                    total: state.articles.length,
                    authors: _authorCount(state.articles),
                    openingEditor: _openingEditor,
                    onWrite: _openNewArticle,
                    search: _search,
                    onSearch: (value) => setState(() => _query = value.trim()),
                    onClearSearch: () {
                      _search.clear();
                      setState(() => _query = '');
                    },
                  ),
                ),
                SliverToBoxAdapter(
                  child: _SuggestedTopicsStrip(
                    onTopic: _openingEditor
                        ? null
                        : (topic) => _openNewArticle(topic: topic),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 14)),
                SliverToBoxAdapter(
                  child: _FilterRow(
                    selectedKind: _kind,
                    mineOnly: _mineOnly,
                    onSelectKind: (kind) {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _kind = kind;
                        _mineOnly = false;
                      });
                    },
                    onToggleMine: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _mineOnly = !_mineOnly;
                        if (_mineOnly) _kind = null;
                      });
                    },
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 2),
                    child: _SortRow(
                      selected: _sort,
                      onSelected: (sort) {
                        HapticFeedback.selectionClick();
                        setState(() => _sort = sort);
                      },
                    ),
                  ),
                ),
                ..._bodySlivers(
                  state: state,
                  featured: featured,
                  feed: feed,
                  bottomPad: bottomPad,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _bodySlivers({
    required ArticlesState state,
    required Article? featured,
    required List<Article> feed,
    required double bottomPad,
  }) {
    if (state.requestState == RequestState.loading && state.articles.isEmpty) {
      return const [
        SliverFillRemaining(hasScrollBody: false, child: _WritersShimmer()),
      ];
    }

    if (state.requestState == RequestState.error && state.articles.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: _WritersMessage(
            icon: Icons.wifi_off_rounded,
            title: AppTexts.writersError,
            actionLabel: AppTexts.tryAgain,
            actionIcon: Icons.refresh_rounded,
            onAction: () => context.read<ArticlesCubit>().refresh(),
          ),
        ),
      ];
    }

    if (state.articles.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: _WritersMessage(
            icon: Icons.auto_stories_outlined,
            title: AppTexts.writersEmpty,
            actionLabel: AppTexts.newArticle,
            onAction: _openingEditor ? null : _openNewArticle,
          ),
        ),
      ];
    }

    if (featured == null && feed.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: _WritersMessage(
            icon: Icons.search_off_rounded,
            title: AppTexts.writersNoResults,
          ),
        ),
      ];
    }

    return [
      if (featured != null) ...[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: _SectionLabel(
              title: AppTexts.writersFeatured,
              icon: Icons.auto_awesome_rounded,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: _FeaturedArticleCard(
              article: featured,
              onOpen: () => ArticleReaderPage.open(context, featured),
              onLike: () => ArticleInteractions.like(context, featured),
              onComment: () => ArticleInteractions.comment(context, featured),
            ),
          ),
        ),
      ],
      if (feed.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: _SectionLabel(
              title: _feedSectionTitle(),
              icon: _sort == _WritersSort.mostRead
                  ? Icons.remove_red_eye_outlined
                  : _sort == _WritersSort.popular
                  ? Icons.local_fire_department_rounded
                  : Icons.menu_book_rounded,
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPad),
          sliver: SliverList.separated(
            itemCount: feed.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final article = feed[index];
              final uid = FirebaseAuth.instance.currentUser?.uid;
              final mine = uid != null && uid == article.authorId;
              return ArticleCard(
                article: article,
                onTap: () => ArticleReaderPage.open(context, article),
                onLike: () => ArticleInteractions.like(context, article),
                onComment: () => ArticleInteractions.comment(context, article),
                onEdit: mine
                    ? () => ArticleEditorPage.open(context, article: article)
                    : null,
                onDelete: mine ? () => _confirmDelete(article) : null,
              );
            },
          ),
        ),
      ] else
        SliverToBoxAdapter(child: SizedBox(height: bottomPad)),
    ];
  }

  String _feedSectionTitle() {
    switch (_sort) {
      case _WritersSort.popular:
        return AppTexts.writersSortPopular;
      case _WritersSort.mostRead:
        return AppTexts.writersSortRead;
      case _WritersSort.latest:
        return AppTexts.writersLatest;
    }
  }

  Future<void> _confirmDelete(Article article) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: HomePageTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          AppTexts.deleteArticle,
          style: TextStyle(color: HomePageTheme.inkPrimary),
        ),
        content: Text(
          AppTexts.confirmDeleteArticle,
          style: TextStyle(color: HomePageTheme.inkMuted),
        ),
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
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    var list = articles.toList();
    if (_mineOnly && uid.isNotEmpty) {
      list = list.where((a) => a.authorId == uid).toList();
    }
    if (_kind != null) {
      list = list.where((a) => a.kind == _kind).toList();
    }
    if (_query.isNotEmpty) {
      final q = _query.toLowerCase();
      list = list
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
    list.sort((a, b) {
      switch (_sort) {
        case _WritersSort.popular:
          return _engagement(b).compareTo(_engagement(a));
        case _WritersSort.mostRead:
          return b.viewsCount.compareTo(a.viewsCount);
        case _WritersSort.latest:
          return _stamp(b).compareTo(_stamp(a));
      }
    });
    return list;
  }

  Article? _featuredOf(List<Article> articles) {
    if (_query.isNotEmpty || _mineOnly || articles.length < 3) return null;
    Article? best;
    var bestScore = -1;
    for (final article in articles) {
      final score = _engagement(article);
      if (score > bestScore) {
        best = article;
        bestScore = score;
      }
    }
    if (best == null || bestScore <= 0) return articles.first;
    return best;
  }

  int _engagement(Article article) =>
      article.likesCount * 4 + article.commentsCount * 3 + article.viewsCount;

  DateTime _stamp(Article article) =>
      article.updatedAt ??
      article.createdAt ??
      DateTime.fromMillisecondsSinceEpoch(0);

  int _authorCount(List<Article> articles) {
    return articles
        .map((a) => a.authorId)
        .where((id) => id.isNotEmpty)
        .toSet()
        .length;
  }
}

class _WritersHeader extends StatelessWidget {
  const _WritersHeader({
    required this.total,
    required this.authors,
    required this.openingEditor,
    required this.onWrite,
    required this.search,
    required this.onSearch,
    required this.onClearSearch,
  });

  final int total;
  final int authors;
  final bool openingEditor;
  final VoidCallback onWrite;
  final TextEditingController search;
  final ValueChanged<String> onSearch;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: HomePageTheme.isDark
                ? const [Color(0xFF261F18), Color(0xFF14110E)]
                : const [Color(0xFFFFFBF6), Color(0xFFF0E6D6)],
          ),
          border: Border.all(color: HomePageTheme.hairline),
          boxShadow: HomePageTheme.cardShadow,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            children: [
              PositionedDirectional(
                top: -18,
                end: -8,
                child: Icon(
                  Icons.format_quote_rounded,
                  size: 108,
                  color: HomePageTheme.inkPrimary.withValues(alpha: 0.06),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: HomePageTheme.inkPrimary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.auto_stories_rounded,
                            size: 16,
                            color: HomePageTheme.canvas,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          AppTexts.discover.toUpperCase(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4,
                            color: HomePageTheme.inkMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            AppTexts.navWriters,
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1,
                              height: 1.02,
                              color: HomePageTheme.inkPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _WriteButton(opening: openingEditor, onTap: onWrite),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppTexts.writersTabHint,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        color: HomePageTheme.inkMuted,
                      ),
                    ),
                    if (total > 0) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _StatPill(
                            icon: Icons.menu_book_rounded,
                            label: AppTexts.writersPiecesCount(total),
                          ),
                          if (authors > 0)
                            _StatPill(
                              icon: Icons.groups_outlined,
                              label: AppTexts.writersAuthorsCount(authors),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 14),
                    _SearchField(
                      controller: search,
                      onChanged: onSearch,
                      onClear: onClearSearch,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WriteButton extends StatelessWidget {
  const _WriteButton({required this.opening, required this.onTap});

  final bool opening;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomePageTheme.inkPrimary,
      borderRadius: BorderRadius.circular(16),
      elevation: 0,
      child: InkWell(
        onTap: opening ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (opening)
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: HomePageTheme.canvas,
                  ),
                )
              else
                Icon(Icons.edit_rounded, size: 16, color: HomePageTheme.canvas),
              const SizedBox(width: 6),
              Text(
                AppTexts.writersWrite,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: HomePageTheme.canvas,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: HomePageTheme.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: HomePageTheme.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.primary2),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: HomePageTheme.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestedTopicsStrip extends StatelessWidget {
  const _SuggestedTopicsStrip({required this.onTopic});

  final ValueChanged<String>? onTopic;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 14,
                  decoration: BoxDecoration(
                    color: AppColors.primary2,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'مواضيع مقترحة',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    color: HomePageTheme.inkPrimary,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              physics: const BouncingScrollPhysics(),
              itemCount: egyptianSuggestedTopics.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final topic = egyptianSuggestedTopics[index];
                return Align(
                  alignment: Alignment.center,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1A1714).withValues(
                            alpha: HomePageTheme.isDark ? 0.28 : 0.05,
                          ),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Material(
                      color: HomePageTheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: onTopic == null
                            ? null
                            : () {
                                HapticFeedback.selectionClick();
                                onTopic!(topic);
                              },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: HomePageTheme.hairline),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.edit_outlined,
                                size: 14,
                                color: AppColors.primary2,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                topic,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: HomePageTheme.inkPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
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
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                onPressed: onClear,
                icon: Icon(
                  Icons.close_rounded,
                  color: HomePageTheme.inkMuted,
                  size: 18,
                ),
              ),
        filled: true,
        fillColor: HomePageTheme.isDark
            ? const Color(0xFF0E0C0A)
            : Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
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
          borderSide: BorderSide(color: AppColors.primary2, width: 1.4),
        ),
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.selectedKind,
    required this.mineOnly,
    required this.onSelectKind,
    required this.onToggleMine,
  });

  final ArticleKind? selectedKind;
  final bool mineOnly;
  final ValueChanged<ArticleKind?> onSelectKind;
  final VoidCallback onToggleMine;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _Chip(
            label: AppTexts.all,
            icon: Icons.grid_view_rounded,
            selected: selectedKind == null && !mineOnly,
            onTap: () => onSelectKind(null),
          ),
          const SizedBox(width: 8),
          _Chip(
            label: AppTexts.writersMine,
            icon: Icons.person_outline_rounded,
            selected: mineOnly,
            onTap: onToggleMine,
          ),
          for (final kind in ArticleKind.values) ...[
            const SizedBox(width: 8),
            _Chip(
              label: Article.kindLabel(kind),
              icon: _iconFor(kind),
              selected: selectedKind == kind,
              onTap: () => onSelectKind(kind),
            ),
          ],
        ],
      ),
    );
  }

  static IconData _iconFor(ArticleKind kind) {
    switch (kind) {
      case ArticleKind.article:
        return Icons.article_outlined;
      case ArticleKind.insight:
        return Icons.lightbulb_outline_rounded;
      case ArticleKind.essay:
        return Icons.menu_book_outlined;
      case ArticleKind.reflection:
        return Icons.self_improvement_rounded;
      case ArticleKind.note:
        return Icons.sticky_note_2_outlined;
    }
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? HomePageTheme.inkPrimary : HomePageTheme.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? Colors.transparent : HomePageTheme.hairline,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 15,
                    color: selected
                        ? HomePageTheme.canvas
                        : HomePageTheme.inkMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? HomePageTheme.canvas
                          : HomePageTheme.inkPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SortRow extends StatelessWidget {
  const _SortRow({required this.selected, required this.onSelected});

  final _WritersSort selected;
  final ValueChanged<_WritersSort> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HomePageTheme.hairline),
      ),
      child: Row(
        children: [
          for (final sort in _WritersSort.values)
            Expanded(
              child: _SortPill(
                label: _label(sort),
                selected: selected == sort,
                onTap: () => onSelected(sort),
              ),
            ),
        ],
      ),
    );
  }

  String _label(_WritersSort sort) {
    switch (sort) {
      case _WritersSort.latest:
        return AppTexts.writersSortLatest;
      case _WritersSort.popular:
        return AppTexts.writersSortPopular;
      case _WritersSort.mostRead:
        return AppTexts.writersSortRead;
    }
  }
}

class _SortPill extends StatelessWidget {
  const _SortPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: selected ? HomePageTheme.inkPrimary : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: selected ? HomePageTheme.canvas : HomePageTheme.inkMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: AppColors.primary2.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 15, color: AppColors.primary2),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: HomePageTheme.inkPrimary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: Container(height: 1, color: HomePageTheme.hairline)),
      ],
    );
  }
}

class _FeaturedArticleCard extends StatelessWidget {
  const _FeaturedArticleCard({
    required this.article,
    required this.onOpen,
    required this.onLike,
    required this.onComment,
  });

  final Article article;
  final VoidCallback onOpen;
  final VoidCallback onLike;
  final VoidCallback onComment;

  @override
  Widget build(BuildContext context) {
    final date = article.updatedAt ?? article.createdAt;
    final dateLabel = date == null
        ? ''
        : DateFormat.MMMd(
            Localizations.localeOf(context).toString(),
          ).format(date);
    final initial = article.authorName.trim().isEmpty
        ? '?'
        : article.authorName.trim().substring(0, 1).toUpperCase();

    final meta = [
      if (dateLabel.isNotEmpty) dateLabel,
      AppTexts.articleMinuteRead(article.minuteRead),
    ].join(' · ');

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: HomePageTheme.heroShadow,
      ),
      child: Material(
        color: const Color(0xFF1A1714),
        borderRadius: BorderRadius.circular(26),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (article.hasImage)
                Stack(
                  children: [
                    ArticleCover(
                      url: article.imageUrl,
                      height: 188,
                      borderRadius: BorderRadius.zero,
                    ),
                    const Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x001A1714), Color(0xFF1A1714)],
                          ),
                        ),
                        child: SizedBox(height: 72),
                      ),
                    ),
                    PositionedDirectional(
                      top: 12,
                      start: 12,
                      end: 12,
                      child: _FeaturedBadges(kind: article.kind),
                    ),
                  ],
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  18,
                  article.hasImage ? 2 : 16,
                  18,
                  16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!article.hasImage) ...[
                      _FeaturedBadges(kind: article.kind),
                      const SizedBox(height: 14),
                    ],
                    Text(
                      article.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textDirection: article.textDirection,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        height: 1.22,
                        letterSpacing: -0.5,
                        color: Colors.white,
                      ),
                    ),
                    if (article.hasSourceEpisode) ...[
                      const SizedBox(height: 10),
                      Material(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: article.canOpenSourceEpisode
                              ? () => openArticleSourceEpisode(context, article)
                              : null,
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  article.canOpenSourceEpisode
                                      ? Icons.play_circle_fill_rounded
                                      : Icons.graphic_eq_rounded,
                                  size: 18,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    article.sourceEpisodeTitle.trim().isEmpty
                                        ? AppTexts.playSourceEpisode
                                        : article.sourceEpisodeTitle.trim(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                if (article.canOpenSourceEpisode &&
                                    article.sourceEpisodeTitle
                                        .trim()
                                        .isNotEmpty)
                                  Text(
                                    AppTexts.playSourceEpisode,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (article.excerpt.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        article.excerpt,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        textDirection: article.textDirection,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Container(
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 15,
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                          child: Text(
                            initial,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (article.authorName.trim().isNotEmpty)
                                Text(
                                  article.authorName.trim(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              if (meta.isNotEmpty)
                                Text(
                                  meta,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white.withValues(alpha: 0.62),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        _MiniStat(
                          icon: article.likedByMe
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          value: '${article.likesCount}',
                          active: article.likedByMe,
                          onTap: onLike,
                        ),
                        const SizedBox(width: 6),
                        _MiniStat(
                          icon: Icons.chat_bubble_outline_rounded,
                          value: '${article.commentsCount}',
                          onTap: onComment,
                        ),
                        const SizedBox(width: 6),
                        _MiniStat(
                          icon: Icons.remove_red_eye_outlined,
                          value: '${article.viewsCount}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeaturedBadges extends StatelessWidget {
  const _FeaturedBadges({required this.kind});

  final ArticleKind kind;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFFE8C27A),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            AppTexts.writersEditorsPick,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
              color: Color(0xFF1A1714),
            ),
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: Text(
            Article.kindLabel(kind),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.value,
    this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String value;
  final VoidCallback? onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 13,
            color: active
                ? const Color(0xFFFF8A8A)
                : Colors.white.withValues(alpha: 0.85),
          ),
          const SizedBox(width: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return child;
    return GestureDetector(onTap: onTap, child: child);
  }
}

class _WritersShimmer extends StatelessWidget {
  const _WritersShimmer();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _bone(height: 168, radius: 22),
          const SizedBox(height: 16),
          _bone(height: 18, width: 120, radius: 8),
          const SizedBox(height: 12),
          _bone(height: 132, radius: 20),
          const SizedBox(height: 12),
          _bone(height: 132, radius: 20),
        ],
      ),
    );
  }

  Widget _bone({
    required double height,
    double? width,
    required double radius,
  }) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: HomePageTheme.surfaceMuted,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class _WritersMessage extends StatelessWidget {
  const _WritersMessage({
    required this.icon,
    required this.title,
    this.actionLabel,
    this.actionIcon = Icons.edit_rounded,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? actionLabel;
  final IconData actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: HomePageTheme.surface,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: HomePageTheme.hairline),
                boxShadow: HomePageTheme.cardShadow,
              ),
              child: Icon(icon, size: 34, color: AppColors.primary2),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 17,
                height: 1.35,
                letterSpacing: -0.2,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: HomePageTheme.inkPrimary,
                  foregroundColor: HomePageTheme.canvas,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: Icon(actionIcon, size: 18),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
