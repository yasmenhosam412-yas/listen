import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:liste/screens/talker_flow/writer_tab/data/article.dart';

class ArticlesStore {
  ArticlesStore({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('articles');

  Future<List<Article>> fetchPublished({
    String? viewerId,
    int limit = 80,
  }) async {
    try {
      final snap = await _col
          .orderBy('updatedAt', descending: true)
          .limit(limit)
          .get();
      return snap.docs
          .map((doc) => Article.fromDoc(doc, viewerId: viewerId))
          .toList();
    } catch (_) {
      final snap = await _col.limit(limit).get();
      final items = snap.docs
          .map((doc) => Article.fromDoc(doc, viewerId: viewerId))
          .toList();
      items.sort(_byUpdated);
      return items;
    }
  }

  Future<List<Article>> fetchMine(String authorId, {String? viewerId}) async {
    final snap = await _col.where('authorId', isEqualTo: authorId).get();
    final items = snap.docs
        .map((doc) => Article.fromDoc(doc, viewerId: viewerId ?? authorId))
        .toList();
    items.sort(_byUpdated);
    return items;
  }

  Future<void> save(Article article, {required bool isNew}) {
    return _col.doc(article.id).set(
          article.toMap(isNew: isNew),
          SetOptions(merge: true),
        );
  }

  Future<void> delete(String id) => _col.doc(id).delete();

  Future<bool> toggleLike({
    required String articleId,
    required String uid,
  }) async {
    final ref = _col.doc(articleId);
    return _firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data() ?? const <String, dynamic>{};
      final likedBy = List<String>.from(
        (data['likedBy'] as List?)?.map((e) => e.toString()) ?? const [],
      );
      final liked = likedBy.contains(uid);
      if (liked) {
        likedBy.remove(uid);
      } else {
        likedBy.add(uid);
      }
      tx.set(
        ref,
        {
          'likedBy': likedBy,
          'likesCount': likedBy.length,
        },
        SetOptions(merge: true),
      );
      return !liked;
    });
  }

  Future<List<ArticleComment>> fetchComments(String articleId) async {
    final col = _col.doc(articleId).collection('comments');
    try {
      final snap = await col
          .orderBy('createdAt', descending: true)
          .limit(80)
          .get();
      return snap.docs.map(ArticleComment.fromDoc).toList();
    } catch (_) {
      final snap = await col.limit(80).get();
      final items = snap.docs.map(ArticleComment.fromDoc).toList();
      items.sort((a, b) {
        final left = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final right = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return left.compareTo(right);
      });
      return items;
    }
  }

  Future<ArticleComment> addComment({
    required String articleId,
    required String uid,
    required String username,
    required String text,
  }) async {
    final commentRef = _col.doc(articleId).collection('comments').doc();
    await _firestore.runTransaction((tx) async {
      final articleRef = _col.doc(articleId);
      final snap = await tx.get(articleRef);
      final data = snap.data() ?? const <String, dynamic>{};
      final commentedBy = List<String>.from(
        (data['commentedBy'] as List?)?.map((e) => e.toString()) ?? const [],
      );
      if (!commentedBy.contains(uid)) commentedBy.add(uid);
      final count = (data['commentsCount'] is num)
          ? (data['commentsCount'] as num).toInt()
          : 0;
      tx.set(
        commentRef,
        {
          'userId': uid,
          'username': username,
          'text': text,
          'createdAt': FieldValue.serverTimestamp(),
        },
      );
      tx.set(
        articleRef,
        {
          'commentedBy': commentedBy,
          'commentsCount': count + 1,
        },
        SetOptions(merge: true),
      );
    });
    return ArticleComment(
      id: commentRef.id,
      userId: uid,
      username: username,
      text: text,
      createdAt: DateTime.now(),
    );
  }

  /// Returns `true` when this viewer counted as a new view.
  Future<bool> recordView(String articleId, {String uid = ''}) async {
    if (articleId.isEmpty) return false;
    final ref = _col.doc(articleId);

    if (uid.isEmpty) {
      await ref.set(
        {'viewsCount': FieldValue.increment(1)},
        SetOptions(merge: true),
      );
      return true;
    }

    return _firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data() ?? const <String, dynamic>{};
      final authorId = (data['authorId'] ?? '').toString();
      if (authorId == uid) return false;

      final viewedBy = List<String>.from(
        (data['viewedBy'] as List?)?.map((e) => e.toString()) ?? const [],
      );
      if (viewedBy.contains(uid)) return false;

      viewedBy.add(uid);
      tx.set(
        ref,
        {
          'viewedBy': viewedBy,
          'viewsCount': FieldValue.increment(1),
        },
        SetOptions(merge: true),
      );
      return true;
    });
  }

  int _byUpdated(Article a, Article b) {
    final left = b.updatedAt ??
        b.createdAt ??
        DateTime.fromMillisecondsSinceEpoch(0);
    final right = a.updatedAt ??
        a.createdAt ??
        DateTime.fromMillisecondsSinceEpoch(0);
    return left.compareTo(right);
  }
}
