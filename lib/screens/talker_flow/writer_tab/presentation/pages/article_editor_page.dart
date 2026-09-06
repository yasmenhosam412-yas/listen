import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/global/get_user_data_by_uid.dart';
import 'package:liste/core/helpers/save_image_cloudinary.dart';
import 'package:liste/core/monetization/creator_access.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/writers_tab/data/egyptian_suggested_topics.dart';
import 'package:liste/screens/talker_flow/writer_tab/data/article.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/controller/articles_cubit.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/widgets/article_image.dart';
import 'package:uuid/uuid.dart';

class ArticleEditorPage extends StatefulWidget {
  const ArticleEditorPage({super.key, this.article, this.initialTitle});

  final Article? article;
  final String? initialTitle;

  static Future<void> open(
    BuildContext context, {
    Article? article,
    String? initialTitle,
  }) {
    final cubit = context.read<ArticlesCubit>();
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: ArticleEditorPage(
            article: article,
            initialTitle: initialTitle,
          ),
        ),
      ),
    );
  }

  @override
  State<ArticleEditorPage> createState() => _ArticleEditorPageState();
}

class _ArticleEditorPageState extends State<ArticleEditorPage> {
  late final TextEditingController _title;
  late final TextEditingController _body;
  late final String _id;
  late ArticleKind _kind;
  bool _saving = false;
  File? _pickedImage;
  String _imageUrl = '';

  @override
  void initState() {
    super.initState();
    _id = widget.article?.id ?? const Uuid().v4();
    _kind = widget.article?.kind ?? ArticleKind.article;
    _title = TextEditingController(
      text: widget.article?.title ?? widget.initialTitle ?? '',
    );
    _body = TextEditingController(text: widget.article?.body ?? '');
    _imageUrl = widget.article?.imageUrl ?? '';
    _title.addListener(_onChanged);
    _body.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _title.removeListener(_onChanged);
    _body.removeListener(_onChanged);
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  int get _wordCount {
    final parts = _body.text.trim().split(RegExp(r'\s+'));
    if (parts.length == 1 && parts.first.isEmpty) return 0;
    return parts.length;
  }

  Future<void> _pickImage() async {
    if (_saving) return;
    final file = await pickArticleImage();
    if (file == null || !mounted) return;
    setState(() => _pickedImage = file);
  }

  void _removeImage() {
    if (_saving) return;
    setState(() {
      _pickedImage = null;
      _imageUrl = '';
    });
  }

  Future<String> _resolveImageUrl() async {
    if (_pickedImage != null) {
      return CloudinaryService.uploadImage(_pickedImage!.path);
    }
    return _imageUrl.trim();
  }

  Future<void> _publish() async {
    if (_saving) return;
    final title = _title.text.trim();
    final body = _body.text.trim();
    if (title.isEmpty || body.isEmpty) {
      Toasts.displayToast(AppTexts.pleaseEnterAllFields);
      return;
    }

    if (_kind == ArticleKind.note && !CreatorAccess.guardNote(context)) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      Toasts.displayToast(AppTexts.pleaseLoginFirst);
      return;
    }

    setState(() => _saving = true);
    try {
      final imageUrl = await _resolveImageUrl();
      if (!mounted) return;
      final cubit = context.read<ArticlesCubit>();
      var authorName = widget.article?.authorName ?? '';
    if (authorName.trim().isEmpty) {
      final profile = await GetUserDataByUID(uid: user.uid).call();
      if (!mounted) return;
      authorName = (profile?.username ?? '').trim();
      if (authorName.isEmpty) {
        authorName = (user.displayName ?? '').trim();
      }
      if (authorName.isEmpty) {
        final email = user.email ?? '';
        authorName = email.contains('@') ? email.split('@').first : AppTexts.creatorWriter;
      }
    }

    final article = Article(
      id: _id,
      title: title,
      body: body,
      kind: _kind,
      authorId: widget.article?.authorId.isNotEmpty == true
          ? widget.article!.authorId
          : user.uid,
      authorName: authorName,
      createdAt: widget.article?.createdAt,
      sourceEpisodeId: widget.article?.sourceEpisodeId ?? '',
      sourceEpisodeTitle: widget.article?.sourceEpisodeTitle ?? '',
      sourceName: widget.article?.sourceName ?? '',
      sourceUrl: widget.article?.sourceUrl ?? '',
      imageUrl: imageUrl,
    );

    final ok = await cubit.save(
          article,
          isNew: widget.article == null,
          isPremium: CreatorAccess.isPremium(context),
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pop();
      return;
    }
    if (!CreatorAccess.isPremium(context)) {
      CreatorAccess.openPaywall(context);
    }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      Toasts.displayToast(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final direction = Article.directionFor(_body.text, _title.text);
    final noteLocked = !context.watch<PremiumCubit>().state.isPremium;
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
            widget.article == null ? AppTexts.newArticle : AppTexts.editArticle,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: FilledButton(
                onPressed: _saving ? null : _publish,
                style: FilledButton.styleFrom(
                  backgroundColor: HomePageTheme.inkPrimary,
                  foregroundColor: HomePageTheme.canvas,
                ),
                child: _saving
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: HomePageTheme.canvas,
                        ),
                      )
                    : Text(AppTexts.publishArticle),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ArticleKind.values.map((kind) {
                final selected = kind == _kind;
                final locked = kind == ArticleKind.note && noteLocked;
                return ChoiceChip(
                  avatar: locked
                      ? const Icon(Icons.lock_rounded, size: 14)
                      : null,
                  label: Text(Article.kindLabel(kind)),
                  selected: selected,
                  onSelected: (_) {
                    if (kind == ArticleKind.note &&
                        !CreatorAccess.guardNote(context)) {
                      return;
                    }
                    setState(() => _kind = kind);
                  },
                  selectedColor: HomePageTheme.inkPrimary,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? HomePageTheme.canvas
                        : HomePageTheme.inkPrimary,
                  ),
                  backgroundColor: HomePageTheme.surface,
                  side: BorderSide(color: HomePageTheme.hairline),
                  showCheckmark: false,
                );
              }).toList(),
            ),
            if (widget.article == null) ...[
              const SizedBox(height: 18),
              Directionality(
                textDirection: TextDirection.rtl,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'مواضيع مقترحة',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Directionality(
                textDirection: TextDirection.rtl,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: egyptianSuggestedTopics.map((topic) {
                    final selected = _title.text.trim() == topic;
                    return ChoiceChip(
                      label: Text(topic),
                      selected: selected,
                      onSelected: (_) {
                        _title.text = topic;
                        _title.selection = TextSelection.collapsed(
                          offset: topic.length,
                        );
                      },
                      selectedColor: HomePageTheme.inkPrimary,
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? HomePageTheme.canvas
                            : HomePageTheme.inkPrimary,
                      ),
                      backgroundColor: HomePageTheme.surface,
                      side: BorderSide(color: HomePageTheme.hairline),
                      showCheckmark: false,
                    );
                  }).toList(),
                ),
              ),
            ],
            const SizedBox(height: 16),
            ArticleImageField(
              file: _pickedImage,
              imageUrl: _imageUrl,
              onPick: _pickImage,
              onRemove: _removeImage,
              enabled: !_saving,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _title,
              textDirection: direction,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                height: 1.25,
                color: HomePageTheme.inkPrimary,
              ),
              decoration: InputDecoration(
                hintText: AppTexts.articleTitleHint,
                hintStyle: TextStyle(
                  color: HomePageTheme.inkPrimary.withValues(alpha: 0.35),
                  fontWeight: FontWeight.w700,
                ),
                border: InputBorder.none,
              ),
            ),
            Text(
              AppTexts.articleWordCount(_wordCount),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: HomePageTheme.inkMuted,
              ),
            ),
            const SizedBox(height: 8),
            Divider(color: HomePageTheme.hairline),
            const SizedBox(height: 8),
            TextField(
              controller: _body,
              textDirection: direction,
              minLines: 14,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              style: TextStyle(
                fontSize: 16.5,
                height: 1.6,
                color: HomePageTheme.inkPrimary,
              ),
              decoration: InputDecoration(
                hintText: AppTexts.articleBodyHint,
                hintStyle: TextStyle(
                  color: HomePageTheme.inkPrimary.withValues(alpha: 0.35),
                ),
                border: InputBorder.none,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
