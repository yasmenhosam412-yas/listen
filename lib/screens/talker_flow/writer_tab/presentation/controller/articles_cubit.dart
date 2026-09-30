import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/monetization/monetization_config.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/talker_flow/writer_tab/data/article.dart';
import 'package:liste/screens/talker_flow/writer_tab/data/articles_store.dart';

class ArticlesState {
  const ArticlesState({
    this.requestState = RequestState.initial,
    this.articles = const [],
    this.saving = false,
    this.error,
    this.successMessage,
  });

  final RequestState requestState;
  final List<Article> articles;
  final bool saving;
  final String? error;
  final String? successMessage;

  ArticlesState copyWith({
    RequestState? requestState,
    List<Article>? articles,
    bool? saving,
    String? error,
    String? successMessage,
    bool clearError = false,
    bool clearMessage = false,
  }) {
    return ArticlesState(
      requestState: requestState ?? this.requestState,
      articles: articles ?? this.articles,
      saving: saving ?? this.saving,
      error: clearError ? null : error ?? this.error,
      successMessage: clearMessage
          ? null
          : successMessage ?? this.successMessage,
    );
  }
}

class ArticlesCubit extends Cubit<ArticlesState> {
  ArticlesCubit({ArticlesStore? store})
    : _store = store ?? ArticlesStore(),
      super(const ArticlesState());

  final ArticlesStore _store;
  static final Set<String> _recordedViewKeys = <String>{};
  bool _mineOnly = false;
  String? _authorId;

  String? get _viewerId => FirebaseAuth.instance.currentUser?.uid;

  Future<void> loadPublished() {
    _mineOnly = false;
    _authorId = null;
    return _load();
  }

  Future<void> loadMine(String authorId) {
    _mineOnly = true;
    _authorId = authorId;
    return _load();
  }

  Future<void> refresh() => _load();

  Future<int> countMine(String authorId) async {
    if (authorId.isEmpty) return 0;
    if (_mineOnly && _authorId == authorId) return state.articles.length;
    final mine = await _store.fetchMine(authorId, viewerId: _viewerId);
    return mine.length;
  }

  Future<void> _load() async {
    emit(
      state.copyWith(
        requestState: RequestState.loading,
        clearError: true,
        clearMessage: true,
      ),
    );
    try {
      final articles = _mineOnly && (_authorId ?? '').isNotEmpty
          ? await _store.fetchMine(_authorId!, viewerId: _viewerId)
          : await _store.fetchPublished(viewerId: _viewerId);
      emit(
        state.copyWith(requestState: RequestState.loaded, articles: articles),
      );
    } catch (e) {
      emit(
        state.copyWith(requestState: RequestState.error, error: e.toString()),
      );
    }
  }

  Future<bool> save(
    Article article, {
    required bool isNew,
    bool isPremium = false,
  }) async {
    emit(state.copyWith(saving: true, clearError: true, clearMessage: true));
    try {
      if (isNew && !isPremium) {
        if (article.kind == ArticleKind.note) {
          emit(
            state.copyWith(
              saving: false,
              error: AppTexts.premiumCreatorNoteLimit,
            ),
          );
          return false;
        }
        final count = _mineOnly
            ? state.articles.length
            : (await _store.fetchMine(article.authorId)).length;
        if (count >= MonetizationConfig.freeCreatorArticleLimit) {
          emit(
            state.copyWith(
              saving: false,
              error: AppTexts.premiumCreatorArticleLimit(
                MonetizationConfig.freeCreatorArticleLimit,
              ),
            ),
          );
          return false;
        }
      }
      await _store
          .save(article, isNew: isNew)
          .timeout(const Duration(seconds: 12));
      emit(
        state.copyWith(saving: false, successMessage: AppTexts.articleSaved),
      );
      // Reload in background so the caller isn't stuck on "saving".
      unawaited(_load());
      return true;
    } catch (e) {
      emit(state.copyWith(saving: false, error: e.toString()));
      return false;
    }
  }

  Future<bool> delete(Article article) async {
    emit(state.copyWith(saving: true, clearError: true, clearMessage: true));
    try {
      await _store.delete(article.id);
      emit(
        state.copyWith(saving: false, successMessage: AppTexts.articleDeleted),
      );
      unawaited(_load());
      return true;
    } catch (e) {
      emit(state.copyWith(saving: false, error: e.toString()));
      return false;
    }
  }

  /// Returns `null` if the user is not signed in, otherwise the new liked state.
  Future<bool?> toggleLike(Article article, {String? actorName}) async {
    final uid = _viewerId;
    if (uid == null || uid.isEmpty) return null;

    final liked = !article.likedByMe;
    final optimistic = article.copyWith(
      likedByMe: liked,
      likesCount: liked
          ? article.likesCount + 1
          : (article.likesCount - 1).clamp(0, 1 << 30),
    );
    _replace(optimistic);

    try {
      final nowLiked = await _store.toggleLike(articleId: article.id, uid: uid);
      if (nowLiked != liked) {
        _replace(
          article.copyWith(
            likedByMe: nowLiked,
            likesCount: nowLiked
                ? article.likesCount + 1
                : (article.likesCount - 1).clamp(0, 1 << 30),
          ),
        );
      }
      if (nowLiked) {
        _notifyWriter(article, kind: 'like', actorName: actorName);
      }
      return nowLiked;
    } catch (e) {
      _replace(article);
      emit(state.copyWith(error: e.toString()));
      return article.likedByMe;
    }
  }

  Future<List<ArticleComment>> commentsFor(String articleId) {
    return _store.fetchComments(articleId);
  }

  Future<ArticleComment?> addComment({
    required String articleId,
    required String text,
    required String username,
    String parentId = '',
    String replyToUserId = '',
    String replyToUsername = '',
  }) async {
    final uid = _viewerId;
    if (uid == null || uid.isEmpty) return null;
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;

    final comment = await _store.addComment(
      articleId: articleId,
      uid: uid,
      username: username,
      text: trimmed,
      parentId: parentId,
      replyToUserId: replyToUserId,
      replyToUsername: replyToUsername,
    );
    final current = _byId(articleId);
    if (current != null) {
      _replace(
        current.copyWith(
          commentsCount: current.commentsCount + 1,
          commentedByMe: true,
        ),
      );
      _notifyAboutComment(
        current,
        actorName: username,
        replyToUserId: replyToUserId,
        commentId: comment.id,
      );
    }
    return comment;
  }

  void _notifyAboutComment(
    Article article, {
    required String actorName,
    required String replyToUserId,
    required String commentId,
  }) {
    final uid = _viewerId ?? '';
    final target = replyToUserId.trim();
    if (target.isNotEmpty && target != uid) {
      final name = actorName.trim().isEmpty
          ? _fallbackActorName()
          : actorName.trim();
      unawaited(
        NotificationService().notifyArticleInteraction(
          kind: 'reply',
          recipientId: target,
          articleId: article.id,
          commentId: commentId,
          title: AppTexts.notificationNewReplyTitle,
          body: AppTexts.notificationArticleReplyBody(name),
        ),
      );
    }
    if (article.authorId.isNotEmpty &&
        article.authorId != uid &&
        article.authorId != target) {
      _notifyWriter(article, kind: 'comment', actorName: actorName);
    }
  }

  void _notifyWriter(
    Article article, {
    required String kind,
    String? actorName,
  }) {
    final name = (actorName ?? '').trim().isEmpty
        ? _fallbackActorName()
        : actorName!.trim();
    final isLike = kind == 'like';
    unawaited(
      NotificationService().notifyArticleInteraction(
        kind: kind,
        recipientId: article.authorId,
        articleId: article.id,
        title: isLike
            ? AppTexts.notificationNewLikeTitle
            : AppTexts.notificationArticleCommentTitle,
        body: isLike
            ? AppTexts.notificationArticleLikeBody(name)
            : AppTexts.notificationArticleCommentBody(name),
      ),
    );
  }

  String _fallbackActorName() {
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

  Future<void> recordView(String articleId) async {
    if (articleId.isEmpty) return;
    final uid = (_viewerId ?? '').trim();
    final key = uid.isEmpty ? 'anon:$articleId' : '$uid:$articleId';
    if (_recordedViewKeys.contains(key)) return;

    try {
      final counted = await _store.recordView(articleId, uid: uid);
      if (counted) {
        _recordedViewKeys.add(key);
        final latest = _byId(articleId);
        if (latest != null) {
          _replace(latest.copyWith(viewsCount: latest.viewsCount + 1));
        }
      } else if (uid.isNotEmpty) {
        // Already counted remotely for this user — don't retry every open.
        _recordedViewKeys.add(key);
      }
    } catch (_) {
      // Leave key unset so a later open can retry.
    }
  }

  Article? _byId(String id) {
    for (final article in state.articles) {
      if (article.id == id) return article;
    }
    return null;
  }

  void _replace(Article updated) {
    emit(
      state.copyWith(
        articles: [
          for (final article in state.articles)
            if (article.id == updated.id) updated else article,
        ],
      ),
    );
  }
}
