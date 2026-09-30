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

class ArticleCommentsSheet extends StatefulWidget {
  const ArticleCommentsSheet({super.key, required this.article});

  final Article article;

  static Future<void> open(BuildContext context, Article article) {
    final cubit = context.read<ArticlesCubit>();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: ArticleCommentsSheet(article: article),
      ),
    );
  }

  @override
  State<ArticleCommentsSheet> createState() => _ArticleCommentsSheetState();
}

class _ArticleCommentsSheetState extends State<ArticleCommentsSheet> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  List<ArticleComment> _comments = const [];
  ArticleComment? _replyingTo;
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  List<ArticleComment> get _roots {
    final ids = _comments.map((comment) => comment.id).toSet();
    return _comments
        .where(
          (comment) =>
              comment.parentId.isEmpty || !ids.contains(comment.parentId),
        )
        .toList();
  }

  Map<String, List<ArticleComment>> get _repliesByParent {
    final ids = _comments.map((comment) => comment.id).toSet();
    final grouped = <String, List<ArticleComment>>{};
    for (final comment in _comments) {
      if (comment.parentId.isEmpty || !ids.contains(comment.parentId)) {
        continue;
      }
      grouped.putIfAbsent(comment.parentId, () => []).add(comment);
    }
    for (final replies in grouped.values) {
      replies.sort((a, b) {
        final left = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final right = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return left.compareTo(right);
      });
    }
    return grouped;
  }

  void _startReply(ArticleComment comment) {
    setState(() => _replyingTo = comment);
    _focus.requestFocus();
  }

  Future<void> _load() async {
    try {
      final comments = await context.read<ArticlesCubit>().commentsFor(
        widget.article.id,
      );
      if (!mounted) return;
      setState(() {
        _comments = comments;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String _displayName() {
    try {
      final fromProfile = context
          .read<ProfileBloc>()
          .state
          .userModel
          ?.username
          .trim();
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
    if (email.isNotEmpty) return email;
    return AppTexts.navWriters;
  }

  Future<void> _send() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      Toasts.displayToast(AppTexts.pleaseLoginFirst);
      return;
    }
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;

    final target = _replyingTo;
    final parentId = target == null
        ? ''
        : (target.parentId.isNotEmpty ? target.parentId : target.id);
    final isReply = parentId.isNotEmpty;

    setState(() => _sending = true);
    try {
      final comment = await context.read<ArticlesCubit>().addComment(
        articleId: widget.article.id,
        text: text,
        username: _displayName(),
        parentId: parentId,
        replyToUserId: target?.userId ?? '',
        replyToUsername: target?.username ?? '',
      );
      if (!mounted) return;
      if (comment == null) {
        Toasts.displayToast(AppTexts.pleaseLoginFirst);
        setState(() => _sending = false);
        return;
      }
      _controller.clear();
      setState(() {
        _comments = [comment, ..._comments];
        _replyingTo = null;
        _sending = false;
      });
      Toasts.displayToast(
        isReply ? AppTexts.replySent : AppTexts.articleCommentSent,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      Toasts.displayToast(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final height = MediaQuery.sizeOf(context).height * 0.72;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: HomePageTheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: HomePageTheme.hairline,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Text(
                    AppTexts.comments,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_comments.length}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: HomePageTheme.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: HomePageTheme.hairline),
            Expanded(
              child: _loading
                  ? Center(
                      child: CircularProgressIndicator(
                        color: HomePageTheme.inkPrimary,
                      ),
                    )
                  : _comments.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(
                          AppTexts.noArticleComments,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: HomePageTheme.inkMuted,
                          ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                      itemCount: _roots.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final comment = _roots[index];
                        final replies =
                            _repliesByParent[comment.id] ?? const [];
                        return _CommentThread(
                          comment: comment,
                          replies: replies,
                          onReply: _startReply,
                        );
                      },
                    ),
            ),
            if (_replyingTo != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                child: Row(
                  children: [
                    Icon(
                      Icons.reply_rounded,
                      size: 16,
                      color: AppColors.primary2,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        AppTexts.articleReplyingTo(
                          _replyingTo!.username.trim().isEmpty
                              ? AppTexts.navWriters
                              : _replyingTo!.username.trim(),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _replyingTo = null),
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: HomePageTheme.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focus,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      style: TextStyle(
                        color: HomePageTheme.inkPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: InputDecoration(
                        hintText: _replyingTo == null
                            ? AppTexts.articleCommentHint
                            : AppTexts.writeYourReplyHint,
                        hintStyle: TextStyle(
                          color: HomePageTheme.inkPrimary.withValues(
                            alpha: 0.4,
                          ),
                        ),
                        filled: true,
                        fillColor: HomePageTheme.canvas,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide(color: HomePageTheme.hairline),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide(color: HomePageTheme.hairline),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide(
                            color: HomePageTheme.inkPrimary,
                            width: 1.2,
                          ),
                        ),
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentThread extends StatelessWidget {
  const _CommentThread({
    required this.comment,
    required this.replies,
    required this.onReply,
  });

  final ArticleComment comment;
  final List<ArticleComment> replies;
  final ValueChanged<ArticleComment> onReply;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CommentTile(comment: comment, onReply: () => onReply(comment)),
        if (replies.isNotEmpty) ...[
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 26),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: BorderDirectional(
                  start: BorderSide(color: HomePageTheme.hairline),
                ),
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 12),
                child: Column(
                  children: [
                    for (var i = 0; i < replies.length; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      _CommentTile(
                        comment: replies[i],
                        compact: true,
                        showReplyTo:
                            replies[i].replyToUserId.isNotEmpty &&
                            replies[i].replyToUserId != comment.userId,
                        onReply: () => onReply(replies[i]),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({
    required this.comment,
    required this.onReply,
    this.compact = false,
    this.showReplyTo = false,
  });

  final ArticleComment comment;
  final VoidCallback onReply;
  final bool compact;
  final bool showReplyTo;

  @override
  Widget build(BuildContext context) {
    final name = comment.username.trim().isEmpty
        ? AppTexts.navWriters
        : comment.username.trim();
    final date = comment.createdAt;
    final dateLabel = date == null
        ? ''
        : DateFormat.MMMd(
            Localizations.localeOf(context).toString(),
          ).add_jm().format(date);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: compact ? 13 : 16,
          backgroundColor: HomePageTheme.surfaceMuted,
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: TextStyle(
              fontSize: compact ? 11 : 14,
              fontWeight: FontWeight.w800,
              color: HomePageTheme.inkPrimary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: HomePageTheme.inkPrimary,
                      ),
                    ),
                  ),
                  if (dateLabel.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Text(
                      dateLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: HomePageTheme.inkMuted,
                      ),
                    ),
                  ],
                ],
              ),
              if (showReplyTo && comment.replyToUsername.trim().isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  AppTexts.articleReplyingTo(comment.replyToUsername.trim()),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary2,
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Text(
                comment.text,
                style: TextStyle(
                  height: 1.4,
                  fontSize: compact ? 13.5 : 14,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: onReply,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  foregroundColor: HomePageTheme.inkMuted,
                ),
                child: Text(
                  AppTexts.articleReply,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
