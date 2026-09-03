import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/core/services/elevenlabs_service.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/admin_flow/stories/data/book_file_reader.dart';
import 'package:liste/screens/admin_flow/stories/domain/entities/story_entity.dart';
import 'package:liste/screens/admin_flow/stories/presentation/controller/stories_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:uuid/uuid.dart';

class AdminStoriesScreen extends StatelessWidget {
  const AdminStoriesScreen({
    super.key,
    this.embedded = false,
    this.bottomInset = 96,
  });

  final bool embedded;
  final double bottomInset;

  static Future<void> openEditor(
    BuildContext context, {
    StoryEntity? story,
    String? initialTitle,
    String? initialText,
  }) {
    return _openEditor(
      context,
      story: story,
      initialTitle: initialTitle,
      initialText: initialText,
    );
  }

  @override
  Widget build(BuildContext context) {
    final themed = Theme(
      data: HomePageTheme.pageTheme(context),
      child: embedded ? _embeddedShell(context) : _fullShell(context),
    );
    return themed;
  }

  Widget _fullShell(BuildContext context) {
    return Scaffold(
      backgroundColor: HomePageTheme.canvas,
      appBar: AppBar(
        backgroundColor: HomePageTheme.canvas,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: HomePageTheme.inkPrimary),
        title: Text(
          AppTexts.storyAudioAdmin,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: HomePageTheme.inkPrimary,
          ),
        ),
        actions: [
          IconButton(
            tooltip: AppTexts.addStory,
            onPressed: () => _openEditor(context),
            icon: Icon(
              Icons.edit_note_rounded,
              color: HomePageTheme.inkPrimary,
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: BlocBuilder<StoriesBloc, StoriesState>(
            builder: (context, state) {
              if (!state.isGenerating && !state.saving) {
                return const SizedBox(height: 2);
              }
              return LinearProgressIndicator(
                minHeight: 2,
                color: HomePageTheme.inkPrimary,
                backgroundColor: HomePageTheme.hairline,
              );
            },
          ),
        ),
      ),
      floatingActionButton: _uploadFab(context),
      body: _storiesBody(context),
    );
  }

  Widget _embeddedShell(BuildContext context) {
    return Stack(
      children: [
        _storiesBody(context),
        Positioned(
          right: 16,
          bottom: embedded ? (bottomInset - 24).clamp(16, 200) : 16,
          child: _uploadFab(context),
        ),
      ],
    );
  }

  Widget _uploadFab(BuildContext context) {
    return BlocBuilder<StoriesBloc, StoriesState>(
      builder: (context, state) {
        return FloatingActionButton.extended(
          onPressed: state.isGenerating || state.saving
              ? null
              : () => _uploadBook(context),
          backgroundColor: HomePageTheme.inkPrimary,
          foregroundColor: HomePageTheme.canvas,
          icon: const Icon(Icons.upload_file_rounded),
          label: Text(AppTexts.uploadBook),
        );
      },
    );
  }

  Widget _storiesBody(BuildContext context) {
    return BlocConsumer<StoriesBloc, StoriesState>(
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
                state.stories.isEmpty) {
              return Center(
                child: CircularProgressIndicator(
                  color: HomePageTheme.inkPrimary,
                ),
              );
            }
            if (state.requestState == RequestState.error &&
                state.stories.isEmpty) {
              return _EmptyState(
                title: state.error ?? AppTexts.error,
                actionLabel: AppTexts.tryAgain,
                onAction: () =>
                    context.read<StoriesBloc>().add(const LoadStoriesEvent()),
              );
            }
            if (state.stories.isEmpty) {
              return _EmptyState(
                title: AppTexts.noStoriesYet,
                actionLabel: AppTexts.addStory,
                onAction: () => _openEditor(context),
              );
            }
            return RefreshIndicator(
              color: HomePageTheme.inkPrimary,
              backgroundColor: HomePageTheme.surface,
              onRefresh: () async {
                context.read<StoriesBloc>().add(const LoadStoriesEvent());
              },
              child: ListView.separated(
                padding: EdgeInsets.fromLTRB(16, 8, 16, bottomInset),
                itemCount: state.stories.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final story = state.stories[index];
                  final generating = state.generatingStoryId == story.id;
                  return _StoryCard(
                    story: story,
                    generating: generating,
                    progressLabel: generating && state.generatingTotal > 0
                        ? AppTexts.generatingAudioProgress(
                            state.generatingChunk,
                            state.generatingTotal,
                          )
                        : null,
                    disabled: state.isGenerating || state.saving,
                    onEdit: () => _openEditor(context, story: story),
                    onGenerate: () =>
                        _onGeneratePressed(context, story),
                  );
                },
              ),
            );
          },
        );
  }

  Future<void> _uploadBook(BuildContext context) async {
    final reader = BookFileReader();
    var dialogShown = false;
    try {
      final file = await reader.pick();
      if (file == null || !context.mounted) return;
      _showExtracting(context);
      dialogShown = true;
      final book = await reader.read(file);
      if (context.mounted && dialogShown) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      if (!context.mounted) return;
      await _openEditor(
        context,
        initialTitle: book.title,
        initialText: book.text,
      );
    } catch (error) {
      if (dialogShown && context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      final message = error is Failure ? error.message : AppTexts.error;
      Toasts.displayToast(message);
    }
  }

  void _showExtracting(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: HomePageTheme.surface,
        content: Row(
          children: [
            CircularProgressIndicator(color: HomePageTheme.inkPrimary),
            const SizedBox(width: 16),
            Expanded(child: Text(AppTexts.extractingBook)),
          ],
        ),
      ),
    );
  }

  Future<void> _onGeneratePressed(
    BuildContext context,
    StoryEntity story,
  ) async {
    if (story.hasAudio) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: HomePageTheme.surface,
          title: Text(AppTexts.regenerateAudio),
          content: Text(AppTexts.confirmRegenerateAudio),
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
    }
    context.read<StoriesBloc>().add(GenerateStoryAudioEvent(story));
  }

  static Future<void> _openEditor(
    BuildContext context, {
    StoryEntity? story,
    String? initialTitle,
    String? initialText,
  }) async {
    final result = await showModalBottomSheet<_StoryDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HomePageTheme.surface,
      builder: (ctx) => _StoryEditorSheet(
        story: story,
        initialTitle: initialTitle,
        initialText: initialText,
      ),
    );
    if (result == null || !context.mounted) return;
    final entity = StoryEntity(
      id: result.id,
      title: result.title,
      text: result.text,
      voiceId: result.voiceId,
      audioUrl: story?.audioUrl,
      audioDuration: story?.audioDuration,
    );
    if (result.generateNow) {
      context.read<StoriesBloc>().add(GenerateStoryAudioEvent(entity));
    } else {
      context.read<StoriesBloc>().add(SaveStoryEvent(entity));
    }
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.auto_stories_rounded,
              size: 42,
              color: HomePageTheme.inkPrimary,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor: HomePageTheme.inkPrimary,
                foregroundColor: HomePageTheme.canvas,
              ),
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoryCard extends StatelessWidget {
  const _StoryCard({
    required this.story,
    required this.generating,
    required this.disabled,
    required this.onEdit,
    required this.onGenerate,
    this.progressLabel,
  });

  final StoryEntity story;
  final bool generating;
  final bool disabled;
  final VoidCallback onEdit;
  final VoidCallback onGenerate;
  final String? progressLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
        border: Border.all(color: HomePageTheme.hairline),
        boxShadow: HomePageTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  story.title.isEmpty ? story.id : story.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: HomePageTheme.inkPrimary,
                  ),
                ),
              ),
              IconButton(
                onPressed: disabled ? null : onEdit,
                icon: Icon(
                  Icons.edit_outlined,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            story.text,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              color: HomePageTheme.inkMuted,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                story.hasAudio
                    ? Icons.check_circle_rounded
                    : Icons.graphic_eq_rounded,
                size: 16,
                color: HomePageTheme.inkMuted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  progressLabel ??
                      (story.hasAudio
                          ? AppTexts.audioReady
                          : AppTexts.audioMissing),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: HomePageTheme.inkMuted,
                  ),
                ),
              ),
              FilledButton(
                onPressed: disabled ? null : onGenerate,
                style: FilledButton.styleFrom(
                  backgroundColor: HomePageTheme.inkPrimary,
                  foregroundColor: HomePageTheme.canvas,
                ),
                child: generating
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: HomePageTheme.canvas,
                        ),
                      )
                    : Text(
                        story.hasAudio
                            ? AppTexts.regenerateAudio
                            : AppTexts.generateAudio,
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StoryDraft {
  const _StoryDraft({
    required this.id,
    required this.title,
    required this.text,
    required this.voiceId,
    required this.generateNow,
  });

  final String id;
  final String title;
  final String text;
  final String voiceId;
  final bool generateNow;
}

class _StoryEditorSheet extends StatefulWidget {
  const _StoryEditorSheet({
    this.story,
    this.initialTitle,
    this.initialText,
  });

  final StoryEntity? story;
  final String? initialTitle;
  final String? initialText;

  @override
  State<_StoryEditorSheet> createState() => _StoryEditorSheetState();
}

class _StoryEditorSheetState extends State<_StoryEditorSheet> {
  late final TextEditingController _title;
  late final TextEditingController _text;
  late final TextEditingController _voice;
  late final String _id;
  bool _extracting = false;

  @override
  void initState() {
    super.initState();
    _id = widget.story?.id ?? const Uuid().v4();
    _title = TextEditingController(
      text: widget.story?.title ?? widget.initialTitle ?? '',
    );
    _text = TextEditingController(
      text: widget.story?.text ?? widget.initialText ?? '',
    );
    _voice = TextEditingController(
      text: widget.story?.voiceId.isNotEmpty == true
          ? widget.story!.voiceId
          : ElevenLabsService.defaultVoiceId,
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    _voice.dispose();
    super.dispose();
  }

  void _submit({required bool generateNow}) {
    if (_extracting) return;
    if (_text.text.trim().isEmpty) {
      Toasts.displayToast(AppTexts.pleaseEnterAllFields);
      return;
    }
    Navigator.pop(
      context,
      _StoryDraft(
        id: _id,
        title: _title.text.trim(),
        text: _text.text.trim(),
        voiceId: _voice.text.trim(),
        generateNow: generateNow,
      ),
    );
  }

  Future<void> _uploadFromEditor() async {
    final reader = BookFileReader();
    try {
      final file = await reader.pick();
      if (file == null || !mounted) return;
      setState(() => _extracting = true);
      final book = await reader.read(file);
      if (!mounted) return;
      setState(() {
        _extracting = false;
        if (_title.text.trim().isEmpty) _title.text = book.title;
        _text.text = book.text;
      });
    } catch (error) {
      if (mounted) setState(() => _extracting = false);
      final message = error is Failure ? error.message : AppTexts.error;
      Toasts.displayToast(message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.story == null ? AppTexts.addStory : AppTexts.editStory,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _title,
              decoration: InputDecoration(
                labelText: AppTexts.title,
                filled: true,
                fillColor: HomePageTheme.canvas,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _text,
              maxLines: 8,
              textDirection: TextDirection.rtl,
              decoration: InputDecoration(
                labelText: AppTexts.storyText,
                alignLabelWithHint: true,
                filled: true,
                fillColor: HomePageTheme.canvas,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _voice,
              decoration: InputDecoration(
                labelText: AppTexts.elevenLabsVoiceId,
                filled: true,
                fillColor: HomePageTheme.canvas,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _extracting ? null : _uploadFromEditor,
              icon: _extracting
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: HomePageTheme.inkPrimary,
                      ),
                    )
                  : const Icon(Icons.upload_file_rounded),
              label: Text(
                _extracting ? AppTexts.extractingBook : AppTexts.uploadBook,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _submit(generateNow: false),
                    child: Text(AppTexts.saveStory),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => _submit(generateNow: true),
                    style: FilledButton.styleFrom(
                      backgroundColor: HomePageTheme.inkPrimary,
                      foregroundColor: HomePageTheme.canvas,
                    ),
                    child: Text(AppTexts.generateAudio),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
