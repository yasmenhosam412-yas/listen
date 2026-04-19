import 'dart:io';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liste/core/helpers/rss_parser.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/core/widgets/custom_text_field.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_model.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/manager/home_talker_bloc.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/widgets/custom_dropdown.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import 'package:uuid_v4/uuid_v4.dart';
import '../../../../../core/helpers/save_image_cloudinary.dart';
import '../../../podcasts_tab/presentation/manager/podcast_bloc.dart';

class PublishTabScreen extends StatefulWidget {
  final String? initialAudioUrl;
  final String? initialTitle;

  const PublishTabScreen({super.key, this.initialAudioUrl, this.initialTitle});

  @override
  State<PublishTabScreen> createState() => _PublishTabScreenState();
}

class _PublishTabScreenState extends State<PublishTabScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _driveLinkController = TextEditingController();
  File? _selectedFile;
  File? _selectedImage;
  bool _isPublishing = false;
  double _uploadProgress = 0.0;
  String _uploadStatus = "";
  ListeningCategory? selectedCategory;
  ContentType _contentType = ContentType.audio;
  CancelToken? _cancelToken;

  @override
  void initState() {
    super.initState();
    if (widget.initialAudioUrl != null) {
      _driveLinkController.text = widget.initialAudioUrl!;
    }
    if (widget.initialTitle != null) {
      _titleController.text = widget.initialTitle!;
    }
    context.read<HomeTalkerBloc>().add(GetPodcastEvent());
    _loadEpisodes();
  }

  void _loadEpisodes() {
    context.read<PodcastBloc>().add(GetPublishEpisodeTalkerEvent());
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: _contentType == ContentType.audio
            ? FileType.audio
            : FileType.video,
      );
      if (result != null && result.files.single.path != null) {
        setState(() {
          _selectedFile = File(result.files.single.path!);
          _driveLinkController.clear();
        });

        if (_contentType == ContentType.video) {
          // _setupVideoPreview(result.files.single.path!);
        }
      }
    } catch (e) {
      Toasts.displayToast("${AppTexts.error}: $e");
    }
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        setState(() => _selectedImage = File(pickedFile.path));
      }
    } catch (e) {
      Toasts.displayToast("${AppTexts.error}: $e");
    }
  }

  void _cancelUpload() {
    if (_cancelToken != null && !_cancelToken!.isCancelled) {
      _cancelToken!.cancel("User cancelled upload");
      setState(() {
        _isPublishing = false;
        _uploadProgress = 0.0;
        _uploadStatus = "";
      });
      Toasts.displayToast("Upload cancelled");
    }
  }

  Future<void> _publish(ListeningCategory category) async {
    if (_contentType == ContentType.rss) {
      if (_driveLinkController.text.isEmpty) {
        Toasts.displayToast("Please enter RSS feed link");
        return;
      }
    } else {
      if (_titleController.text.isEmpty ||
          _descriptionController.text.isEmpty ||
          (_selectedFile == null && _driveLinkController.text.isEmpty) ||
          _selectedImage == null) {
        Toasts.displayToast(
          AppTexts.pleaseFillAllFields,
          backGround: AppColors.primary2,
        );
        return;
      }
    }

    setState(() {
      _isPublishing = true;
      _uploadProgress = 0.0;
      _uploadStatus = _contentType == ContentType.rss
          ? "Processing RSS..."
          : "Uploading Image...";
      _cancelToken = CancelToken();
    });

    try {
      String imageUrl = '';
      String title = _titleController.text;
      String desc = _descriptionController.text;
      String mediaUrl = _driveLinkController.text;

      if (_contentType == ContentType.rss) {
        final metadata = await RssParser.getMetadata(mediaUrl);
        if (metadata != null) {
          title = metadata.title;
          desc = metadata.description;
          imageUrl = metadata.imageUrl;
        } else {
          Toasts.displayToast(
            "Could not fetch RSS metadata. Please check the link.",
          );
          setState(() => _isPublishing = false);
          return;
        }
      } else {
        imageUrl = await CloudinaryService.uploadImage(
          _selectedImage!.path,
          cancelToken: _cancelToken,
          onProgress: (sent, total) {
            if (total > 0) {
              setState(() {
                _uploadProgress = (sent / total) * 0.2;
              });
            }
          },
        );

        setState(() {
          _uploadStatus = "Preparing Media...";
        });

        if (_contentType == ContentType.youtube) {
          mediaUrl = _driveLinkController.text;
          setState(() => _uploadProgress = 1.0);
        } else if (_selectedFile != null) {
          mediaUrl = await CloudinaryService.uploadMedia(
            _selectedFile!.path,
            cancelToken: _cancelToken,
            onProgress: (sent, total) {
              if (total > 0) {
                setState(() {
                  _uploadProgress = 0.2 + (sent / total) * 0.8;
                });
              }
            },
          );
        } else if (_driveLinkController.text.isNotEmpty) {
          if (_driveLinkController.text.contains("cloudinary.com")) {
            mediaUrl = _driveLinkController.text;
            setState(() => _uploadProgress = 1.0);
          } else if (_driveLinkController.text.startsWith("http")) {
            mediaUrl = await CloudinaryService.uploadMediaFromUrl(
              _driveLinkController.text,
              onProgress: (sent, total) {
                if (total > 0) {
                  setState(() {
                    _uploadProgress = 0.2 + (sent / total) * 0.8;
                  });
                }
              },
            );
          } else {
            mediaUrl = _driveLinkController.text;
          }
        }
      }

      final uuid = UUIDv4().toString();
      if (!mounted) return;

      context.read<HomeTalkerBloc>().add(
        PublishEpisodeTalkerEvent(
          publishModel: PodcastEpisodePublishModel(
            imageUrl: imageUrl,
            title: title,
            desc: desc,
            mediaUrl: mediaUrl,
            userId: FirebaseAuth.instance.currentUser!.uid,
            uuid: uuid,
            category: category,
            contentType: _contentType,
            viewers: 0,
            completions: 0,
            reviewMdoel: [],
            reviewsCount: 0,
            likes: 0,
          ),
        ),
      );
    } catch (e) {
      if (e is DioException && CancelToken.isCancel(e)) return;
      Toasts.displayToast("${AppTexts.error}: $e");
      if (mounted) {
        setState(() => _isPublishing = false);
      }
    } finally {
      if (mounted) {
        setState(() {
          _uploadProgress = 0.0;
          _uploadStatus = "";
        });
      }
    }
  }

  void _resetFields() {
    _titleController.clear();
    _descriptionController.clear();
    _driveLinkController.clear();
    setState(() {
      _selectedFile = null;
      _selectedImage = null;
      _isPublishing = false;
      _uploadProgress = 0.0;
      _uploadStatus = "";
      selectedCategory = null;
    });
  }

  void _showDeleteDialog() {
    final homeTalkerBloc = context.read<HomeTalkerBloc>();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: Colors.white,
        title: Text(AppTexts.deletee),
        content: Text(AppTexts.sureE),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppTexts.cancel,
              style: const TextStyle(color: Colors.black),
            ),
          ),
          TextButton(
            onPressed: () {
              setState(() => _isPublishing = true);
              homeTalkerBloc.add(DeletePodcastEvent());
              Navigator.pop(context);
            },
            child: Text(
              AppTexts.yes,
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  void _showEditPodcastDialog(PodcastModel podcast) {
    final titleController = TextEditingController(text: podcast.podcastName);
    final descController = TextEditingController(text: podcast.podcastDesc);
    ListeningCategory? category = podcast.podcastCategory;
    File? newImage;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Text(
                  AppTexts.editProfile,
                  style: AppTextStyles.font16Black.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () async {
                    final picker = ImagePicker();
                    final pickedFile = await picker.pickImage(
                      source: ImageSource.gallery,
                    );
                    if (pickedFile != null) {
                      setDialogState(() => newImage = File(pickedFile.path));
                    }
                  },
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: Colors.grey.shade100,
                      border: Border.all(color: Colors.grey.shade300),
                      image: newImage != null
                          ? DecorationImage(
                              image: FileImage(newImage!),
                              fit: BoxFit.cover,
                            )
                          : (podcast.podcastImage != null &&
                                    podcast.podcastImage!.isNotEmpty
                                ? DecorationImage(
                                    image: NetworkImage(podcast.podcastImage!),
                                    fit: BoxFit.cover,
                                  )
                                : null),
                    ),
                    child:
                        (newImage == null &&
                            (podcast.podcastImage == null ||
                                podcast.podcastImage!.isEmpty))
                        ? const Icon(
                            Icons.add_a_photo,
                            size: 30,
                            color: AppColors.primary2,
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 24),
                CustomTextField(
                  controller: titleController,
                  hintText: AppTexts.podcastTitle,
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: descController,
                  hintText: AppTexts.podcastDesc,
                ),
                const SizedBox(height: 12),
                CustomDropdown(
                  hintText: AppTexts.selectCatOne,
                  items: ListeningCategory.values,
                  value: category,
                  onChanged: (val) {
                    setDialogState(() => category = val);
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: CustomElevatedButton(
                    backgroundColor: AppColors.primary2,
                    text: AppTexts.saveChanges,
                    onPressed: () {
                      context.read<HomeTalkerBloc>().add(
                        CreatePodcastEvent(
                          podcastModel: PodcastModel(
                            podcastImage:
                                newImage?.path ?? podcast.podcastImage,
                            podcastName: titleController.text,
                            podcastDesc: descController.text,
                            podcastCategory: category,
                            podcastId: podcast.podcastId,
                          ),
                        ),
                      );
                      Navigator.pop(context);
                    },
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<HomeTalkerBloc, HomeTalkerState>(
      listener: (context, state) {
        if (state.requestState == RequestState.loaded) {
          if (_isPublishing) {
            Toasts.displayToast(AppTexts.podcastPublishedSuccessfully);
            _resetFields();
          }
        }
        if (state.requestState == RequestState.error) {
          Toasts.displayToast(state.errorMessage);
          setState(() => _isPublishing = false);
        }
      },
      builder: (context, state) {
        bool isLoading =
            state.requestStateGetPodcast == RequestState.loading ||
            state.requestStateGetPodcast == RequestState.initial ||
            (state.requestState == RequestState.loading && !_isPublishing);

        if (isLoading) {
          return const Scaffold(
            backgroundColor: Colors.white,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primary2),
            ),
          );
        }

        if (state.requestStateGetPodcast == RequestState.error) {
          return Scaffold(
            body: Center(child: Text(state.errorMessageGetPodcast)),
          );
        }

        bool hasPodcast =
            state.podcastModel != null &&
            state.podcastModel?.podcastName != null &&
            state.podcastModel?.podcastName?.isNotEmpty == true;

        return Scaffold(
          key: ValueKey(hasPodcast ? 'podcast_active' : 'podcast_none'),
          appBar: AppBar(
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            backgroundColor: Colors.white,
            centerTitle: true,
            title: Text(
              hasPodcast ? "Publish to Channel" : "Create Your Channel",
              style: AppTextStyles.font16Black.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            actions: hasPodcast
                ? [
                    IconButton(
                      onPressed: () {
                        _showEditPodcastDialog(state.podcastModel!);
                      },
                      icon: const Icon(
                        Icons.edit_note_rounded,
                        color: AppColors.primary2,
                        size: 28,
                      ),
                    ),
                    IconButton(
                      onPressed: _showDeleteDialog,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.red,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ]
                : null,
          ),
          body: hasPodcast
              ? _buildCreateEpisodeView(state)
              : _buildCreatePodcastView(state),
        );
      },
    );
  }

  Widget _buildCreatePodcastView(HomeTalkerState state) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 30),
            Center(
              child: GestureDetector(
                onTap: _isPublishing ? null : _pickImage,
                child: Container(
                  width: 160,
                  height: 200,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                    border: Border.all(color: Colors.grey.shade200),
                    image: _selectedImage != null
                        ? DecorationImage(
                            image: FileImage(_selectedImage!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: _selectedImage == null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.add_a_photo_outlined,
                              size: 40,
                              color: AppColors.primary2,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              "Channel Photo",
                              style: AppTextStyles.font14Black.copyWith(
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 40),
            CustomTextField(
              controller: _titleController,
              hintText: "Channel Title",
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _descriptionController,
              hintText: "Channel Description",
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            CustomDropdown(
              hintText: AppTexts.selectCatOne,
              items: ListeningCategory.values,
              value: selectedCategory,
              onChanged: (val) {
                setState(() => selectedCategory = val);
              },
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: CustomElevatedButton(
                backgroundColor: AppColors.primary2,
                text: _isPublishing ? AppTexts.loading : "Create Channel",
                onPressed: _isPublishing
                    ? null
                    : () {
                        if (_selectedImage?.path.isNotEmpty == true &&
                            _titleController.text.isNotEmpty &&
                            _descriptionController.text.isNotEmpty &&
                            selectedCategory != null) {
                          setState(() => _isPublishing = true);
                          context.read<HomeTalkerBloc>().add(
                            CreatePodcastEvent(
                              podcastModel: PodcastModel(
                                podcastImage: _selectedImage?.path ?? "",
                                podcastName: _titleController.text,
                                podcastDesc: _descriptionController.text,
                                podcastCategory: selectedCategory,
                              ),
                            ),
                          );
                        } else {
                          Toasts.displayToast(AppTexts.pleaseEnterAllFields);
                        }
                      },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreateEpisodeView(HomeTalkerState state) {
    return Stack(
      children: [
        SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildContentTypeSelector(),
                const SizedBox(height: 24),

                if (_contentType != ContentType.rss)
                  Center(
                    child: GestureDetector(
                      onTap: _isPublishing ? null : _pickImage,
                      child: Container(
                        width: 140,
                        height: 180,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                          border: Border.all(color: Colors.grey.shade200),
                          image: _selectedImage != null
                              ? DecorationImage(
                                  image: FileImage(_selectedImage!),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: _selectedImage == null
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.add_a_photo_outlined,
                                    size: 36,
                                    color: AppColors.primary2,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    "Cover Photo",
                                    style: AppTextStyles.font14Black.copyWith(
                                      color: Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              )
                            : null,
                      ),
                    ),
                  ),
                const SizedBox(height: 30),
                if (_contentType != ContentType.rss) ...[
                  CustomTextField(
                    controller: _titleController,
                    hintText: AppTexts.title,
                    enabled: !_isPublishing,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _descriptionController,
                    maxLines: 4,
                    hintText: AppTexts.description,
                    enabled: !_isPublishing,
                  ),
                  const SizedBox(height: 20),
                ],
                if (_contentType == ContentType.rss) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primary2.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.primary2.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.rss_feed_rounded,
                              color: AppColors.primary2,
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              "What is RSS?",
                              style: AppTextStyles.font16Black.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary2,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "RSS (Really Simple Syndication) allows you to sync your entire podcast from other platforms (like Spotify for Podcasters, RSS.com, etc.) automatically.",
                          style: AppTextStyles.font14Black.copyWith(
                            fontSize: 13,
                            height: 1.5,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "• Automatically imports all episodes.\n"
                          "• Fetches title, description, and cover photo from your feed.\n"
                          "• Keeps your channel updated whenever you publish elsewhere.",
                          style: AppTextStyles.font14Black.copyWith(
                            fontSize: 12,
                            height: 1.6,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
                if (_contentType != ContentType.youtube &&
                    _contentType != ContentType.rss) ...[
                  GestureDetector(
                    onTap: _isPublishing ? null : _pickFile,
                    child: Container(
                      height: 65,
                      decoration: BoxDecoration(
                        color: _selectedFile == null
                            ? Colors.white
                            : AppColors.primary2.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _selectedFile == null
                              ? Colors.grey.shade300
                              : AppColors.primary2,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _selectedFile == null
                                ? (_contentType == ContentType.audio
                                      ? Icons.audio_file_outlined
                                      : Icons.video_file_outlined)
                                : Icons.check_circle_rounded,
                            color: AppColors.primary2,
                            size: 28,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _selectedFile == null
                                ? (_contentType == ContentType.audio
                                      ? AppTexts.selectAudioFile
                                      : "Select Video File")
                                : (_contentType == ContentType.audio
                                      ? AppTexts.audioSelected
                                      : "Video Selected"),
                            style: AppTextStyles.font14Black.copyWith(
                              fontWeight: FontWeight.w600,
                              color: _selectedFile == null
                                  ? Colors.black87
                                  : AppColors.primary2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20.0),
                    child: Row(
                      children: [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16.0),
                          child: Text(
                            "OR",
                            style: TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Expanded(child: Divider()),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.amber.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: Colors.amber,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            "Enter a direct link to your media (Google Drive, Dropbox, etc.)",
                            style: AppTextStyles.font14Black.copyWith(
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                CustomTextField(
                  controller: _driveLinkController,
                  hintText: _contentType == ContentType.youtube
                      ? "Paste YouTube link here..."
                      : _contentType == ContentType.rss
                      ? "Paste RSS feed link here..."
                      : "Paste link here...",
                  enabled: !_isPublishing,
                  onChanged: (val) {
                    if (val.isNotEmpty &&
                        _contentType != ContentType.youtube &&
                        _contentType != ContentType.rss) {
                      setState(() => _selectedFile = null);
                    }
                  },
                ),
                const SizedBox(height: 40),
                SizedBox(
                  height: 55,
                  child: CustomElevatedButton(
                    onPressed: _isPublishing
                        ? null
                        : () {
                            if (state.podcastModel?.podcastCategory != null) {
                              _publish(state.podcastModel!.podcastCategory!);
                            } else {
                              Toasts.displayToast(AppTexts.pleaseSelect);
                            }
                          },
                    text: _isPublishing ? AppTexts.loading : "Publish Content",
                    backgroundColor: AppColors.primary2,
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
        if (_isPublishing)
          Container(
            color: Colors.black.withValues(alpha: 0.6),
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 100,
                          height: 100,
                          child: CircularProgressIndicator(
                            value: _uploadProgress,
                            color: AppColors.primary2,
                            strokeWidth: 8,
                            backgroundColor: Colors.grey.shade100,
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        Text(
                          "${(_uploadProgress * 100).toInt()}%",
                          style: AppTextStyles.font16Black.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      _uploadStatus,
                      style: AppTextStyles.font16Black.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Please wait while we process your file",
                      style: AppTextStyles.font14Black.copyWith(
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: _cancelUpload,
                        child: const Text(
                          "Cancel Upload",
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildContentTypeSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Row(
            children: [
              Expanded(
                child: _buildTypeButton(
                  title: "Audio",
                  icon: Icons.mic_none_rounded,
                  isSelected: _contentType == ContentType.audio,
                  onTap: () => setState(() {
                    _contentType = ContentType.audio;
                    _selectedFile = null;
                  }),
                ),
              ),
              Expanded(
                child: _buildTypeButton(
                  title: "Video",
                  icon: Icons.videocam_outlined,
                  isSelected: _contentType == ContentType.video,
                  onTap: () => setState(() {
                    _contentType = ContentType.video;
                    _selectedFile = null;
                  }),
                ),
              ),
              Expanded(
                child: _buildTypeButton(
                  title: "YouTube",
                  icon: Icons.play_circle_outline,
                  isSelected: _contentType == ContentType.youtube,
                  onTap: () => setState(() {
                    _contentType = ContentType.youtube;
                    _selectedFile = null;
                  }),
                ),
              ),
              Expanded(
                child: _buildTypeButton(
                  title: "RSS",
                  icon: Icons.rss_feed_rounded,
                  isSelected: _contentType == ContentType.rss,
                  onTap: () => setState(() {
                    _contentType = ContentType.rss;
                    _selectedFile = null;
                  }),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTypeButton({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? AppColors.primary2 : Colors.grey,
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                style: AppTextStyles.font14Black.copyWith(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? AppColors.primary2 : Colors.grey,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
