import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/coach/coach_cubit.dart';
import 'package:liste/core/coach/widgets/coach_points_burst.dart';
import 'package:liste/core/coach/widgets/coach_reflection_banner.dart';
import 'package:liste/core/global/get_user_data_by_uid.dart';
import 'package:liste/core/helpers/save_image_cloudinary.dart';
import 'package:liste/core/monetization/creator_access.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/episode_share.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/player_theme.dart';
import 'package:liste/screens/talker_flow/writer_tab/data/article.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/controller/articles_cubit.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/widgets/article_image.dart';
import 'package:uuid/uuid.dart';

class PodcastNoteSheet extends StatefulWidget {
  const PodcastNoteSheet({
    super.key,
    required this.episode,
    required this.episodeTitle,
    this.sourceName = '',
  });

  final EpisodeModel episode;
  final String episodeTitle;
  final String sourceName;

  static Future<void> open(
    BuildContext context, {
    required EpisodeModel episode,
    required String episodeTitle,
    String sourceName = '',
  }) {
    if (!CreatorAccess.guardNote(context)) {
      return Future.value();
    }
    CoachCubit? coachCubit;
    try {
      coachCubit = context.read<CoachCubit>();
    } catch (_) {}

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        Widget sheet = BlocProvider(
          create: (_) => ArticlesCubit(),
          child: PodcastNoteSheet(
            episode: episode,
            episodeTitle: episodeTitle,
            sourceName: sourceName,
          ),
        );
        if (coachCubit != null) {
          sheet = BlocProvider<CoachCubit>.value(
            value: coachCubit,
            child: sheet,
          );
        }
        return sheet;
      },
    );
  }

  @override
  State<PodcastNoteSheet> createState() => _PodcastNoteSheetState();
}

class _PodcastNoteSheetState extends State<PodcastNoteSheet> {
  late final TextEditingController _title;
  late final TextEditingController _body;
  bool _saving = false;
  File? _pickedImage;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: _readyTitle());
    _body = TextEditingController();
  }

  String _podcastName() {
    final fromEpisode = widget.episode.podcastName.trim();
    if (fromEpisode.isNotEmpty) return fromEpisode;
    try {
      final home = context.read<HomeBloc>().state;
      final id = widget.episode.uuid;
      final uid = (widget.episode.userId ?? '').trim();
      bool matches(PodcastSeriesModel series) {
        if (uid.isNotEmpty && series.uuid == uid) return true;
        return series.episodes.any((e) => e.uuid == id);
      }

      for (final series in home.popularContentModel?.podcastSeries ?? const []) {
        if (matches(series) && series.name.trim().isNotEmpty) {
          return series.name.trim();
        }
      }
      for (final series in home.searchResult ?? const []) {
        if (matches(series) && series.name.trim().isNotEmpty) {
          return series.name.trim();
        }
      }
    } catch (_) {}
    return '';
  }

  String _readyTitle() {
    final podcast = _podcastName();
    if (podcast.isNotEmpty) {
      return AppTexts.podcastNoteDefaultTitle(podcast);
    }
    final episode = widget.episodeTitle.trim();
    if (episode.isNotEmpty) {
      return AppTexts.podcastNoteDefaultTitle(episode);
    }
    return AppTexts.podcastNoteTitle;
  }

  Future<void> _pickImage() async {
    if (_saving) return;
    final file = await pickArticleImage();
    if (file == null || !mounted) return;
    setState(() => _pickedImage = file);
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  String _shareUrl() {
    if (widget.episode.uuid.isEmpty) return '';
    return EpisodeShare.urlFor(
      widget.episode,
      title: widget.episodeTitle,
      source: widget.sourceName,
    );
  }

  Future<void> _publish() async {
    if (_saving) return;
    final title = _title.text.trim();
    final body = _body.text.trim();
    if (title.isEmpty || body.isEmpty) {
      Toasts.displayToast(AppTexts.pleaseEnterAllFields);
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      Toasts.displayToast(AppTexts.pleaseLoginFirst);
      return;
    }

    setState(() => _saving = true);
    try {
      var authorName = '';
      final profile = await GetUserDataByUID(uid: user.uid)
          .call()
          .timeout(const Duration(seconds: 5));
      if (!mounted) return;
      authorName = (profile?.username ?? '').trim();
      if (authorName.isEmpty) {
        authorName = (user.displayName ?? '').trim();
      }
      if (authorName.isEmpty) {
        final email = user.email ?? '';
        authorName = email.contains('@')
            ? email.split('@').first
            : AppTexts.creatorWriter;
      }

      var imageUrl = '';
      if (_pickedImage != null) {
        imageUrl = await CloudinaryService.uploadImage(_pickedImage!.path)
            .timeout(const Duration(seconds: 30));
        if (!mounted) return;
      }

      final article = Article(
        id: const Uuid().v4(),
        title: title,
        body: body,
        kind: ArticleKind.note,
        authorId: user.uid,
        authorName: authorName,
        sourceEpisodeId: widget.episode.uuid,
        sourceEpisodeTitle: widget.episodeTitle.trim(),
        sourceName: () {
          final podcast = _podcastName();
          if (podcast.isNotEmpty) return podcast;
          return widget.sourceName.trim();
        }(),
        sourceUrl: _shareUrl(),
        imageUrl: imageUrl,
      );

      final ok = await context.read<ArticlesCubit>().save(
            article,
            isNew: true,
            isPremium: CreatorAccess.isPremium(context),
          );
      if (!mounted) return;
      setState(() => _saving = false);
      if (!ok) {
        final error = context.read<ArticlesCubit>().state.error;
        if (error != null && error.isNotEmpty) {
          Toasts.displayToast(error);
        }
        if (!CreatorAccess.isPremium(context)) {
          CreatorAccess.openPaywall(context);
        }
        return;
      }

      final earned = await awardAndAnimateCoachNotePoints(
        context,
        episodeId: widget.episode.uuid,
      );
      if (!mounted) return;
      if (!earned) {
        Toasts.displayToast(AppTexts.podcastNoteShared);
      }
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      Toasts.displayToast(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final direction = Article.directionFor(_body.text, _title.text);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        decoration: BoxDecoration(
          color: PlayerTheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: PlayerTheme.hairline,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  AppTexts.podcastNoteTitle,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: PlayerTheme.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppTexts.podcastNoteHint,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: PlayerTheme.inkMuted,
                  ),
                ),
                const SizedBox(height: 12),
                const CoachReflectionBanner(),
                ArticleImageField(
                  file: _pickedImage,
                  onPick: _pickImage,
                  onRemove: _pickedImage == null
                      ? null
                      : () => setState(() => _pickedImage = null),
                  enabled: !_saving,
                  height: 140,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _title,
                  textDirection: direction,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: PlayerTheme.ink,
                  ),
                  decoration: InputDecoration(
                    prefixIcon: Icon(
                      Icons.graphic_eq_rounded,
                      color: PlayerTheme.inkMuted,
                    ),
                    hintText: AppTexts.articleTitleHint,
                    hintStyle: TextStyle(
                      color: PlayerTheme.ink.withValues(alpha: 0.35),
                      fontWeight: FontWeight.w700,
                    ),
                    filled: true,
                    fillColor: HomePageTheme.canvas,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: PlayerTheme.hairline),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: PlayerTheme.hairline),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: PlayerTheme.ink,
                        width: 1.2,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                    controller: _body,
                    textDirection: direction,
                    autofocus: true,
                    minLines: 6,
                    maxLines: 10,
                    keyboardType: TextInputType.multiline,
                    style: TextStyle(
                      fontSize: 15.5,
                      height: 1.5,
                      color: PlayerTheme.ink,
                    ),
                    decoration: InputDecoration(
                      hintText: context.watch<CoachCubit>().state.hasCoach
                          ? AppTexts.coachReflectionPrompt
                          : AppTexts.podcastNoteBodyHint,
                      hintStyle: TextStyle(
                        color: PlayerTheme.ink.withValues(alpha: 0.35),
                      ),
                      filled: true,
                      fillColor: HomePageTheme.canvas,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: PlayerTheme.hairline),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: PlayerTheme.hairline),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: PlayerTheme.ink,
                          width: 1.2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.all(14),
                    ),
                  ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _publish,
                    style: FilledButton.styleFrom(
                      backgroundColor: PlayerTheme.ink,
                      foregroundColor: HomePageTheme.canvas,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: _saving
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: HomePageTheme.canvas,
                            ),
                          )
                        : const Icon(Icons.edit_note_rounded, size: 20),
                    label: Text(
                      AppTexts.shareToWriters,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
