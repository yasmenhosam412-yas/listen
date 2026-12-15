import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liste/core/moderation/presentation/guidelines_gate.dart';
import 'package:liste/core/monetization/creator_access.dart';
import 'package:liste/core/monetization/monetization_config.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/monetization/premium_state.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_model.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/manager/home_talker_bloc.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/widgets/create_episode_body.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/widgets/create_podcast_body.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/widgets/premium_publish_options.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/widgets/podcast_header.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_state.dart';
import 'package:uuid/uuid.dart';

import '../../../../../core/utils/bloc_enum.dart';

class PublishTabScreen extends StatefulWidget {
  final String? initialAudioUrl;
  final String? initialTitle;
  final String? initialDescription;

  const PublishTabScreen({
    super.key,
    this.initialAudioUrl,
    this.initialTitle,
    this.initialDescription,
  });

  @override
  State<PublishTabScreen> createState() => _PublishTabScreenState();
}

class _PublishTabScreenState extends State<PublishTabScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _driveLinkController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController();

  File? _selectedFile;
  File? _selectedImage;

  ListeningCategory? selectedCategory;
  ContentType _contentType = ContentType.audio;
  DateTime? _scheduledAt;

  bool _isPickingImage = false;
  bool _isEditingChannel = false;
  bool _hasShownSuccess = false;
  String _preEditTitle = '';
  String _preEditDescription = '';
  File? _preEditImage;

  RequestState? _previousActionState;

  @override
  void initState() {
    super.initState();

    if (widget.initialAudioUrl != null) {
      _driveLinkController.text = widget.initialAudioUrl!;
    }

    if (widget.initialTitle != null) {
      _titleController.text = widget.initialTitle!;
    }

    if (widget.initialDescription != null &&
        widget.initialDescription!.trim().isNotEmpty) {
      _descriptionController.text = widget.initialDescription!;
    }
  }

  Future<void> _pickImage() async {
    if (_isPickingImage) return;

    _isPickingImage = true;

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);

      if (picked != null) {
        setState(() => _selectedImage = File(picked.path));
      }
    } finally {
      _isPickingImage = false;
    }
  }

  Future<void> _pickFile() async {
    final isAudio = _contentType == ContentType.audio;
    final result = await FilePicker.platform.pickFiles(
      type: isAudio ? FileType.audio : FileType.custom,
      allowedExtensions: isAudio
          ? null
          : const ['mp4', 'mov', 'm4v', 'webm', 'mkv', 'avi'],
    );

    if (result?.files.single.path != null) {
      setState(() {
        _selectedFile = File(result!.files.single.path!);
        _driveLinkController.clear();
      });
    }
  }

  Future<void> _publish(ListeningCategory category, int publishedCount) async {
    final hasTitle = _titleController.text.trim().isNotEmpty;
    final hasDesc = _descriptionController.text.trim().isNotEmpty;
    final hasImage = _selectedImage != null;
    final hasFile = _selectedFile != null;
    final hasLink = _driveLinkController.text.trim().isNotEmpty;

    bool isValid = false;

    switch (_contentType) {
      case ContentType.audio:
      case ContentType.video:
        isValid = hasTitle && hasDesc && hasImage && (hasFile || hasLink);
        break;

      case ContentType.youtube:
        isValid = hasTitle && hasDesc && hasImage && hasLink;
        break;

      case ContentType.rss:
        isValid = hasLink;
        break;
      default:
        break;
    }

    if (!isValid) {
      Toasts.displayToast(AppTexts.pleaseFillAllFields);
      return;
    }

    if (!CreatorAccess.guardEpisode(
      context,
      publishedCount: publishedCount,
      isRss: _contentType == ContentType.rss,
    )) {
      return;
    }

    if (!await ensureCommunityGuidelinesAccepted(context)) return;
    if (!mounted) return;

    var categoryName = _categoryController.text.trim().replaceAll(
      RegExp(r'\s+'),
      ' ',
    );
    if (categoryName.length > 40) {
      categoryName = categoryName.substring(0, 40).trim();
    }

    context.read<HomeTalkerBloc>().add(
      PublishEpisodeTalkerEvent(
        publishModel: PodcastEpisodePublishModel(
          imageUrl: _selectedImage?.path ?? "",
          title: _titleController.text,
          desc: _descriptionController.text,
          mediaUrl: _selectedFile?.path ?? _driveLinkController.text,
          userId: FirebaseAuth.instance.currentUser!.uid,
          uuid: const Uuid().v4(),
          category: category,
          contentType: _contentType,
          reviewMdoel: [],
          categoryName: categoryName,
          scheduledAtMs: _scheduledAt?.millisecondsSinceEpoch,
        ),
      ),
    );
  }

  void _reset() {
    _titleController.clear();
    _descriptionController.clear();
    _driveLinkController.clear();
    _categoryController.clear();

    setState(() {
      _selectedFile = null;
      _selectedImage = null;
      selectedCategory = null;
      _isEditingChannel = false;
    });
  }

  void _deletePodcast() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: HomePageTheme.surface,
          title: Text(
            AppTexts.deletePodcast,
            style: TextStyle(color: HomePageTheme.inkPrimary),
          ),
          content: Text(
            AppTexts.deletePodcastConfirm,
            style: TextStyle(color: HomePageTheme.inkMuted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                AppTexts.cancel,
                style: TextStyle(color: HomePageTheme.inkMuted),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                context.read<HomeTalkerBloc>().add(DeletePodcastEvent());
              },
              child: Text(
                AppTexts.deletePodcastAction,
                style: const TextStyle(color: Color(0xFFC44536)),
              ),
            ),
          ],
        );
      },
    );
  }

  void _startEditingChannel(PodcastModel podcast) {
    _preEditTitle = _titleController.text;
    _preEditDescription = _descriptionController.text;
    _preEditImage = _selectedImage;

    _titleController.text = podcast.podcastName ?? '';
    _descriptionController.text = podcast.podcastDesc ?? '';

    setState(() {
      selectedCategory = podcast.podcastCategory;
      _selectedImage = null;
      _isEditingChannel = true;
    });
  }

  void _cancelEditingChannel() {
    if (!_isEditingChannel) return;

    _titleController.text = _preEditTitle;
    _descriptionController.text = _preEditDescription;

    setState(() {
      _selectedImage = _preEditImage;
      selectedCategory = null;
      _isEditingChannel = false;
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _driveLinkController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  List<String> _existingEpisodeCategories(
    List<PodcastEpisodePublishModel> published,
    ListeningCategory? channelCategory,
  ) {
    final names = <String>{};
    for (final episode in published) {
      final name = episode.categoryName.trim();
      if (name.isNotEmpty) names.add(name);
    }
    final channelName = channelCategory?.displayName.trim() ?? '';
    if (channelName.isNotEmpty) names.add(channelName);
    final sorted = names.toList()..sort();
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<HomeTalkerBloc, HomeTalkerState>(
      listener: (context, state) {
        final actionState = state.requestStateAction;
        final wasLoading = _previousActionState == RequestState.loading;
        final isSuccess = actionState == RequestState.loaded && wasLoading;
        final isError = actionState == RequestState.error && wasLoading;

        if (isSuccess && !_hasShownSuccess) {
          _hasShownSuccess = true;
          _reset();
          context.read<PodcastBloc>().add(GetPublishEpisodeTalkerEvent());
        }

        if (isError) {
          Toasts.displayToast(state.errorMessage);
        }

        if (actionState == RequestState.loading) {
          _hasShownSuccess = false;
        }

        _previousActionState = actionState;
      },
      builder: (context, state) {
        final hasPodcast =
            !state.nullPodcastModel &&
            state.podcastModel != null &&
            state.podcastModel!.podcastId != null &&
            state.podcastModel!.podcastId!.isNotEmpty;

        final isInitialLoading =
            state.requestStateGetPodcast == RequestState.loading &&
            state.podcastModel == null &&
            !state.nullPodcastModel;

        final isActionLoading =
            state.requestStateAction == RequestState.loading;

        final showLoader = isInitialLoading || isActionLoading;

        return PopScope(
          canPop: !_isEditingChannel,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            _cancelEditingChannel();
          },
          child: Scaffold(
            backgroundColor: HomePageTheme.canvas,
            body: Column(
              children: [
                SafeArea(
                  bottom: false,
                  child: PodcastHeader(
                    hasPodcast: hasPodcast,
                    isEditing: _isEditingChannel,
                    onEdit: () {
                      if (state.podcastModel != null) {
                        _startEditingChannel(state.podcastModel!);
                      }
                    },
                    onDelete: _deletePodcast,
                    onCancelEdit: _cancelEditingChannel,
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      (hasPodcast && !_isEditingChannel)
                          ? BlocBuilder<PodcastBloc, PodcastTalkerState>(
                              buildWhen: (prev, curr) =>
                                  prev.published != curr.published,
                              builder: (context, podcastState) {
                                return BlocBuilder<PremiumCubit, PremiumState>(
                                  buildWhen: (prev, next) =>
                                      prev.isPremium != next.isPremium,
                                  builder: (context, premiumState) {
                                    final atLimit =
                                        !CreatorAccess.canPublishEpisode(
                                          context,
                                          podcastState.published.length,
                                        );
                                    return CreateEpisodeBody(
                                      contentType: _contentType,
                                      selectedImage: _selectedImage,
                                      selectedFile: _selectedFile,
                                      titleController: _titleController,
                                      descriptionController:
                                          _descriptionController,
                                      driveLinkController: _driveLinkController,
                                      categoryController: _categoryController,
                                      existingCategories:
                                          _existingEpisodeCategories(
                                            podcastState.published,
                                            state.podcastModel?.podcastCategory,
                                          ),
                                      isPublishing: isActionLoading,
                                      episodeQuotaLabel:
                                          context
                                              .read<PremiumCubit>()
                                              .unlocksNonCore
                                          ? null
                                          : AppTexts.premiumCreatorEpisodeQuota(
                                              podcastState.published.length,
                                              MonetizationConfig
                                                  .freeCreatorEpisodeLimit,
                                            ),
                                      onQuotaTap:
                                          context
                                              .read<PremiumCubit>()
                                              .unlocksNonCore
                                          ? null
                                          : () => CreatorAccess.openPaywall(
                                              context,
                                            ),
                                      rssLocked: !CreatorAccess.canUseRss(
                                        context,
                                      ),
                                      onRssLocked: () =>
                                          CreatorAccess.guardEpisode(
                                            context,
                                            publishedCount:
                                                podcastState.published.length,
                                            isRss: true,
                                          ),
                                      publishLocked: atLimit,
                                      onPublishLocked: () =>
                                          CreatorAccess.guardEpisode(
                                            context,
                                            publishedCount:
                                                podcastState.published.length,
                                            isRss:
                                                _contentType == ContentType.rss,
                                          ),
                                      onTypeChanged: (t) => setState(() {
                                        _contentType = t;
                                        _selectedFile = null;
                                      }),
                                      onPickImage: _pickImage,
                                      onPickFile: _pickFile,
                                      onPublish: () {
                                        if (state
                                                .podcastModel
                                                ?.podcastCategory !=
                                            null) {
                                          _publish(
                                            state
                                                .podcastModel!
                                                .podcastCategory!,
                                            podcastState.published.length,
                                          );
                                        }
                                      },
                                      onDriveLinkChanged: (v) =>
                                          _driveLinkController.text = v,
                                      extra: PremiumPublishOptions(
                                        scheduledAt: _scheduledAt,
                                        onSchedule: (v) =>
                                            setState(() => _scheduledAt = v),
                                      ),
                                    );
                                  },
                                );
                              },
                            )
                          : CreatePodcastBody(
                              selectedImage: _selectedImage,
                              imageUrl: state.podcastModel?.podcastImage,
                              titleController: _titleController,
                              descriptionController: _descriptionController,
                              selectedCategory: selectedCategory,
                              isPublishing: isActionLoading,
                              isEditing: _isEditingChannel,
                              onPickImage: _pickImage,
                              onCategoryChanged: (v) =>
                                  setState(() => selectedCategory = v),
                              onCreateChannel: () async {
                                if (_titleController.text.isEmpty ||
                                    _descriptionController.text.isEmpty ||
                                    (selectedCategory == null &&
                                        state.podcastModel?.podcastCategory ==
                                            null)) {
                                  Toasts.displayToast(
                                    AppTexts.pleaseEnterAllFields,
                                  );
                                  return;
                                }

                                if (!_isEditingChannel &&
                                    _selectedImage == null) {
                                  Toasts.displayToast(
                                    AppTexts.selectChannelPhoto,
                                  );
                                  return;
                                }

                                if (!_isEditingChannel &&
                                    !await ensureCommunityGuidelinesAccepted(
                                      context,
                                    )) {
                                  return;
                                }
                                if (!context.mounted) return;

                                context.read<HomeTalkerBloc>().add(
                                  _isEditingChannel
                                      ? UpdatePodcastEvent(
                                          podcastModel: PodcastModel(
                                            podcastImage:
                                                _selectedImage?.path ??
                                                state
                                                    .podcastModel
                                                    ?.podcastImage,
                                            podcastName: _titleController.text,
                                            podcastDesc:
                                                _descriptionController.text,
                                            podcastCategory:
                                                selectedCategory ??
                                                state
                                                    .podcastModel
                                                    ?.podcastCategory,
                                            podcastId:
                                                state.podcastModel?.podcastId,
                                          ),
                                        )
                                      : CreatePodcastEvent(
                                          podcastModel: PodcastModel(
                                            podcastImage: _selectedImage!.path,
                                            podcastName: _titleController.text,
                                            podcastDesc:
                                                _descriptionController.text,
                                            podcastCategory: selectedCategory,
                                          ),
                                        ),
                                );
                              },
                            ),
                      if (showLoader)
                        ColoredBox(
                          color: HomePageTheme.canvas.withValues(alpha: 0.92),
                          child: Center(
                            child: Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 36,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 18,
                              ),
                              decoration: BoxDecoration(
                                color: HomePageTheme.surface,
                                borderRadius: BorderRadius.circular(
                                  HomePageTheme.radiusMd,
                                ),
                                border: Border.all(
                                  color: HomePageTheme.hairline,
                                ),
                                boxShadow: HomePageTheme.cardShadow,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircularProgressIndicator(
                                    color: HomePageTheme.inkPrimary,
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    AppTexts.pleaseWait,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: HomePageTheme.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: LinearProgressIndicator(
                                      minHeight: 6,
                                      color: HomePageTheme.inkPrimary,
                                      backgroundColor:
                                          HomePageTheme.surfaceMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
