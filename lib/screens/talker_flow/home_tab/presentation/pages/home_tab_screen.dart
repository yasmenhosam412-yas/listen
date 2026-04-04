import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/paddings.dart';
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
  const PublishTabScreen({super.key});

  @override
  State<PublishTabScreen> createState() => _PublishTabScreenState();
}

class _PublishTabScreenState extends State<PublishTabScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _driveLinkController = TextEditingController();
  File? _selectedAudio;
  File? _selectedImage;
  bool _isPublishing = false;
  double _uploadProgress = 0.0;
  String _uploadStatus = "";
  ListeningCategory? selectedCategory;

  @override
  void initState() {
    super.initState();
    context.read<HomeTalkerBloc>().add(GetPodcastEvent());
    _loadEpisodes();
  }

  void _loadEpisodes() {
    context.read<PodcastBloc>().add(GetPublishEpisodeTalkerEvent());
  }

  Future<void> _pickAudio() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['mp3', 'wav', 'm4a', 'aac'],
      );
      if (result != null && result.files.single.path != null) {
        setState(() {
          _selectedAudio = File(result.files.single.path!);
          _driveLinkController.clear();
        });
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

  Future<void> _publish(ListeningCategory category) async {
    if (_titleController.text.isEmpty ||
        _descriptionController.text.isEmpty ||
        (_selectedAudio == null && _driveLinkController.text.isEmpty) ||
        _selectedImage == null) {
      Toasts.displayToast(
        AppTexts.pleaseFillAllFields,
        backGround: AppColors.primary2,
      );
      return;
    }

    setState(() {
      _isPublishing = true;
      _uploadProgress = 0.0;
      _uploadStatus = "Uploading Image...";
    });

    try {
      final imageUrl = await CloudinaryService.uploadImage(
        _selectedImage!.path,
        onProgress: (sent, total) {
          if (total > 0) {
            setState(() {
              _uploadProgress =
                  (sent / total) * 0.2;
            });
          }
        },
      );

      String audioUrl = '';
      setState(() {
        _uploadStatus = "Uploading Audio...";
      });

      if (_selectedAudio != null) {
        audioUrl = await CloudinaryService.uploadAudio(
          _selectedAudio!.path,
          onProgress: (sent, total) {
            if (total > 0) {
              setState(() {
                _uploadProgress = 0.2 + (sent / total) * 0.8;
              });
            }
          },
        );
      } else if (_driveLinkController.text.isNotEmpty) {
        audioUrl = await CloudinaryService.uploadAudioFromUrl(
          _driveLinkController.text,
          onProgress: (sent, total) {
            if (total > 0) {
              setState(() {
                _uploadProgress = 0.2 + (sent / total) * 0.8;
              });
            }
          },
        );
      }

      final uuid = UUIDv4().toString();
      if (!mounted) return;

      context.read<HomeTalkerBloc>().add(
        PublishEpisodeTalkerEvent(
          publishModel: PodcastEpisodePublishModel(
            imageUrl: imageUrl,
            title: _titleController.text,
            desc: _descriptionController.text,
            audioUrl: audioUrl,
            userId: FirebaseAuth.instance.currentUser!.uid,
            uuid: uuid,
            category: category,
            viewers: 0,
            completions: 0,
            reviewMdoel: [],
            reviewsCount: 0,
            likes: 0,
          ),
        ),
      );
    } catch (e) {
      Toasts.displayToast("${AppTexts.error}: $e");
    } finally {
      setState(() {
        _isPublishing = false;
        _uploadProgress = 0.0;
        _uploadStatus = "";
      });
    }
  }

  void _resetFields() {
    _titleController.clear();
    _descriptionController.clear();
    _driveLinkController.clear();
    setState(() {
      _selectedAudio = null;
      _selectedImage = null;
      _isPublishing = false;
      _uploadProgress = 0.0;
      selectedCategory = null;
    });
  }

  void _showDeleteDialog() {
    final homeTalkerBloc = context.read<HomeTalkerBloc>();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(AppTexts.deletee),
        content: Text(AppTexts.sureE),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppTexts.cancel, style: TextStyle(color: Colors.black)),
          ),
          TextButton(
            onPressed: () {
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
              spacing: 12,
              children: [
                Text(AppTexts.editProfile, style: AppTextStyles.font16Black),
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
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: Colors.grey.shade200,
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
                        ? const Icon(Icons.add_a_photo)
                        : null,
                  ),
                ),
                CustomTextField(
                  controller: titleController,
                  hintText: AppTexts.podcastTitle,
                ),
                CustomTextField(
                  controller: descController,
                  hintText: AppTexts.podcastDesc,
                ),
                CustomDropdown(
                  hintText: AppTexts.selectCatOne,
                  items: ListeningCategory.values,
                  value: category,
                  onChanged: (val) {
                    setDialogState(() => category = val);
                  },
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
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
                const SizedBox(height: 16),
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
          }
          _resetFields();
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
            surfaceTintColor: Colors.transparent,
            backgroundColor: hasPodcast ? Colors.white : AppColors.primary2,
            centerTitle: true,
            title: Text(
              hasPodcast
                  ? AppTexts.createPodcastEpisode
                  : AppTexts.createPodcast,
              style: hasPodcast
                  ? AppTextStyles.font16Black
                  : AppTextStyles.font16White,
            ),
            actions: hasPodcast
                ? [
                    IconButton(
                      onPressed: () {
                        _showEditPodcastDialog(state.podcastModel!);
                      },
                      icon: const Icon(Icons.edit, color: AppColors.primary2),
                    ),
                    IconButton(
                      onPressed: _showDeleteDialog,
                      icon: const Icon(Icons.delete, color: Colors.red),
                    ),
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
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12),
      child: SingleChildScrollView(
        child: Column(
          spacing: AppPadding.medium,
          children: [
            Center(
              child: GestureDetector(
                onTap: _isPublishing ? null : _pickImage,
                child: Container(
                  width: MediaQuery.sizeOf(context).width * 0.5,
                  height: MediaQuery.sizeOf(context).width * 0.7,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: Colors.grey.shade200,
                    image: _selectedImage != null
                        ? DecorationImage(
                            image: FileImage(_selectedImage!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: _selectedImage == null
                      ? const Icon(Icons.add_a_photo, size: 40)
                      : null,
                ),
              ),
            ),
            CustomTextField(
              controller: _titleController,
              hintText: AppTexts.podcastTitle,
            ),
            CustomTextField(
              controller: _descriptionController,
              hintText: AppTexts.podcastDesc,
            ),
            CustomDropdown(
              hintText: AppTexts.selectCatOne,
              items: ListeningCategory.values,
              value: selectedCategory,
              onChanged: (val) {
                setState(() => selectedCategory = val);
              },
            ),
            Center(
              child: SizedBox(
                width: MediaQuery.sizeOf(context).width * 0.9,
                child: CustomElevatedButton(
                  backgroundColor: AppColors.primary2,
                  text: AppTexts.createPodcast,
                  onPressed: () {
                    if (_selectedImage?.path.isNotEmpty == true &&
                        _titleController.text.isNotEmpty &&
                        _descriptionController.text.isNotEmpty &&
                        selectedCategory != null) {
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
            padding: const EdgeInsets.all(16),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: GestureDetector(
                      onTap: _isPublishing ? null : _pickImage,
                      child: Container(
                        width: MediaQuery.sizeOf(context).width * 0.5,
                        height: MediaQuery.sizeOf(context).width * 0.7,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: Colors.grey.shade200,
                          image: _selectedImage != null
                              ? DecorationImage(
                                  image: FileImage(_selectedImage!),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: _selectedImage == null
                            ? const Icon(Icons.add_a_photo, size: 40)
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  CustomTextField(
                    controller: _titleController,
                    hintText: AppTexts.title,
                    enabled: !_isPublishing,
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    controller: _descriptionController,
                    maxLines: 4,
                    hintText: AppTexts.description,
                    enabled: !_isPublishing,
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: _isPublishing ? null : _pickAudio,
                    child: Container(
                      height: 60,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade400),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _selectedAudio == null
                                ? Icons.audiotrack
                                : Icons.check_circle,
                            color: AppColors.primary2,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _selectedAudio == null
                                ? AppTexts.selectAudioFile
                                : AppTexts.audioSelected,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12.0),
                    child: Row(
                      children: [
                        const Expanded(child: Divider()),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: Text(
                            AppTexts.or,
                            style: AppTextStyles.font14Black.copyWith(
                              color: Colors.grey,
                            ),
                          ),
                        ),
                        const Expanded(child: Divider()),
                      ],
                    ),
                  ),
                  Center(
                    child: Text(
                      AppTexts.hintLink,

                      textAlign: TextAlign.center,
                      style: AppTextStyles.font16Black.copyWith(fontSize: 14),
                    ),
                  ),
                  SizedBox(height: AppPadding.small),
                  CustomTextField(
                    controller: _driveLinkController,
                    hintText: AppTexts.enterAudioLink,
                    enabled: !_isPublishing,
                    onChanged: (val) {
                      if (val.isNotEmpty) {
                        setState(() => _selectedAudio = null);
                      }
                    },
                  ),
                  const SizedBox(height: 20),
                  CustomElevatedButton(
                    onPressed: _isPublishing
                        ? null
                        : () {
                            if (state.podcastModel?.podcastCategory != null) {
                              _publish(state.podcastModel!.podcastCategory!);
                            } else {
                              Toasts.displayToast(AppTexts.pleaseSelect);
                            }
                          },
                    text: _isPublishing
                        ? AppTexts.loading
                        : AppTexts.publishPodcast,
                    backgroundColor: AppColors.primary2,
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedOpacity(
          opacity: _isPublishing ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 300),
          child: IgnorePointer(
            ignoring: !_isPublishing,
            child: Container(
              color: Colors.black.withValues(alpha: 0.5),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 80,
                          height: 80,
                          child: CircularProgressIndicator(
                            value: _uploadProgress,
                            color: AppColors.primary2,
                            strokeWidth: 6,
                            backgroundColor: Colors.white24,
                          ),
                        ),
                        Text(
                          "${(_uploadProgress * 100).toInt()}%",
                          style: AppTextStyles.font16White.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(_uploadStatus, style: AppTextStyles.font16White),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
