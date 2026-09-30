import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:liste/core/utils/app_texts.dart';

enum ArticleKind { article, insight, essay, reflection, note }

class Article {
  const Article({
    required this.id,
    required this.title,
    required this.body,
    required this.kind,
    required this.authorId,
    required this.authorName,
    this.createdAt,
    this.updatedAt,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.viewsCount = 0,
    this.likedByMe = false,
    this.commentedByMe = false,
    this.sourceEpisodeId = '',
    this.sourceEpisodeTitle = '',
    this.sourceName = '',
    this.sourceUrl = '',
    this.imageUrl = '',
  });

  final String id;
  final String title;
  final String body;
  final ArticleKind kind;
  final String authorId;
  final String authorName;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final int likesCount;
  final int commentsCount;
  final int viewsCount;
  final bool likedByMe;
  final bool commentedByMe;
  final String sourceEpisodeId;
  final String sourceEpisodeTitle;
  final String sourceName;
  final String sourceUrl;
  final String imageUrl;

  bool get hasImage => imageUrl.trim().isNotEmpty;

  bool get hasSourceEpisode =>
      sourceEpisodeId.trim().isNotEmpty || sourceEpisodeTitle.trim().isNotEmpty;

  bool get canOpenSourceEpisode => sourceEpisodeId.trim().isNotEmpty;

  String get excerpt {
    final compact = body.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (compact.length <= 160) return compact;
    return '${compact.substring(0, 160).trim()}…';
  }

  int get wordCount {
    final parts = body.trim().split(RegExp(r'\s+'));
    if (parts.length == 1 && parts.first.isEmpty) return 0;
    return parts.length;
  }

  int get minuteRead {
    if (wordCount <= 0) return 1;
    return (wordCount / 200).ceil().clamp(1, 99);
  }

  TextDirection get textDirection => directionFor(body, title);

  Article copyWith({
    String? title,
    String? body,
    ArticleKind? kind,
    String? authorName,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? likesCount,
    int? commentsCount,
    int? viewsCount,
    bool? likedByMe,
    bool? commentedByMe,
    String? sourceEpisodeId,
    String? sourceEpisodeTitle,
    String? sourceName,
    String? sourceUrl,
    String? imageUrl,
  }) {
    return Article(
      id: id,
      title: title ?? this.title,
      body: body ?? this.body,
      kind: kind ?? this.kind,
      authorId: authorId,
      authorName: authorName ?? this.authorName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      viewsCount: viewsCount ?? this.viewsCount,
      likedByMe: likedByMe ?? this.likedByMe,
      commentedByMe: commentedByMe ?? this.commentedByMe,
      sourceEpisodeId: sourceEpisodeId ?? this.sourceEpisodeId,
      sourceEpisodeTitle: sourceEpisodeTitle ?? this.sourceEpisodeTitle,
      sourceName: sourceName ?? this.sourceName,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  static TextDirection directionFor(String body, [String title = '']) {
    for (final rune in '$title $body'.trim().runes) {
      if (rune >= 0x0600 && rune <= 0x06FF) return TextDirection.rtl;
      if (rune >= 0x0750 && rune <= 0x077F) return TextDirection.rtl;
      if (rune >= 0x08A0 && rune <= 0x08FF) return TextDirection.rtl;
      if ((rune >= 0x0041 && rune <= 0x005A) ||
          (rune >= 0x0061 && rune <= 0x007A)) {
        return TextDirection.ltr;
      }
    }
    return TextDirection.ltr;
  }

  static ArticleKind kindFrom(String? raw) {
    return ArticleKind.values.firstWhere(
      (value) => value.name == raw,
      orElse: () => ArticleKind.article,
    );
  }

  static String kindLabel(ArticleKind kind) {
    switch (kind) {
      case ArticleKind.article:
        return AppTexts.articleKindArticle;
      case ArticleKind.insight:
        return AppTexts.articleKindInsight;
      case ArticleKind.essay:
        return AppTexts.articleKindEssay;
      case ArticleKind.reflection:
        return AppTexts.articleKindReflection;
      case ArticleKind.note:
        return AppTexts.articleKindNote;
    }
  }

  factory Article.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    String? viewerId,
  }) {
    final data = doc.data() ?? const <String, dynamic>{};
    final likedBy = _stringList(data['likedBy']);
    final commentedBy = _stringList(data['commentedBy']);
    return Article(
      id: doc.id,
      title: (data['title'] ?? '').toString(),
      body: (data['body'] ?? '').toString(),
      kind: kindFrom(data['kind']?.toString()),
      authorId: (data['authorId'] ?? '').toString(),
      authorName: (data['authorName'] ?? '').toString(),
      createdAt: _date(data['createdAt']),
      updatedAt: _date(data['updatedAt']),
      likesCount: _int(data['likesCount'], likedBy.length),
      commentsCount: _int(data['commentsCount'], commentedBy.length),
      viewsCount: _int(data['viewsCount'], 0),
      likedByMe:
          viewerId != null && viewerId.isNotEmpty && likedBy.contains(viewerId),
      commentedByMe:
          viewerId != null &&
          viewerId.isNotEmpty &&
          commentedBy.contains(viewerId),
      sourceEpisodeId: (data['sourceEpisodeId'] ?? '').toString(),
      sourceEpisodeTitle: (data['sourceEpisodeTitle'] ?? '').toString(),
      sourceName: (data['sourceName'] ?? '').toString(),
      sourceUrl: (data['sourceUrl'] ?? '').toString(),
      imageUrl: (data['imageUrl'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap({required bool isNew}) {
    return {
      'title': title.trim(),
      'body': body.trim(),
      'kind': kind.name,
      'authorId': authorId,
      'authorName': authorName.trim(),
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      if (isNew) 'likesCount': 0,
      if (isNew) 'commentsCount': 0,
      if (isNew) 'viewsCount': 0,
      if (isNew) 'likedBy': <String>[],
      if (isNew) 'commentedBy': <String>[],
      if (isNew) 'viewedBy': <String>[],
      if (sourceEpisodeId.trim().isNotEmpty)
        'sourceEpisodeId': sourceEpisodeId.trim(),
      if (sourceEpisodeTitle.trim().isNotEmpty)
        'sourceEpisodeTitle': sourceEpisodeTitle.trim(),
      if (sourceName.trim().isNotEmpty) 'sourceName': sourceName.trim(),
      if (sourceUrl.trim().isNotEmpty) 'sourceUrl': sourceUrl.trim(),
      'imageUrl': imageUrl.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static List<String> _stringList(dynamic value) {
    if (value is! List) return const [];
    return value.map((item) => item.toString()).toList();
  }

  static int _int(dynamic value, int fallback) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static DateTime? _date(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.tryParse(value?.toString() ?? '');
  }
}

class ArticleComment {
  const ArticleComment({
    required this.id,
    required this.userId,
    required this.username,
    required this.text,
    this.createdAt,
    this.parentId = '',
    this.replyToUserId = '',
    this.replyToUsername = '',
  });

  final String id;
  final String userId;
  final String username;
  final String text;
  final DateTime? createdAt;

  /// Empty for a top-level comment. Replies point at the root comment.
  final String parentId;
  final String replyToUserId;
  final String replyToUsername;

  bool get isReply => parentId.isNotEmpty;

  factory ArticleComment.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return ArticleComment(
      id: doc.id,
      userId: (data['userId'] ?? '').toString(),
      username: (data['username'] ?? '').toString(),
      text: (data['text'] ?? '').toString(),
      createdAt: Article._date(data['createdAt']),
      parentId: (data['parentId'] ?? '').toString(),
      replyToUserId: (data['replyToUserId'] ?? '').toString(),
      replyToUsername: (data['replyToUsername'] ?? '').toString(),
    );
  }
}
