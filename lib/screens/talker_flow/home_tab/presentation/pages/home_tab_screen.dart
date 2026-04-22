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
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_model.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/manager/home_talker_bloc.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/widgets/create_episode_body.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/widgets/create_podcast_body.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/widgets/podcast_header.dart';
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

  void _loadEpisodes() =>
      context.read<PodcastBloc>().add(GetPublishEpisodeTalkerEvent());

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
          Toasts.displayToast("RSS metadata error.");
          setState(() => _isPublishing = false);
          return;
        }
      } else {
        imageUrl = await CloudinaryService.uploadImage(
          _selectedImage!.path,
          cancelToken: _cancelToken,
          onProgress: (sent, total) {
            if (total > 0) {
              setState(() => _uploadProgress = (sent / total) * 0.2);
            }
          },
        );
        setState(() => _uploadStatus = "Preparing Media...");
        if (_contentType == ContentType.youtube) {
          mediaUrl = _driveLinkController.text;
          setState(() => _uploadProgress = 1.0);
        } else if (_selectedFile != null) {
          mediaUrl = await CloudinaryService.uploadMedia(
            _selectedFile!.path,
            cancelToken: _cancelToken,
            onProgress: (sent, total) {
              if (total > 0) {
                setState(() => _uploadProgress = 0.2 + (sent / total) * 0.8);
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
                  setState(() => _uploadProgress = 0.2 + (sent / total) * 0.8);
                }
              },
            );
          } else {
            mediaUrl = _driveLinkController.text;
          }
        }
      }

      if (!mounted) return;
      context.read<HomeTalkerBloc>().add(
        PublishEpisodeTalkerEvent(
          publishModel: PodcastEpisodePublishModel(
            imageUrl: imageUrl,
            title: title,
            desc: desc,
            mediaUrl: mediaUrl,
            userId: FirebaseAuth.instance.currentUser!.uid,
            uuid: UUIDv4().toString(),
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
      if (mounted) setState(() => _isPublishing = false);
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
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
              context.read<HomeTalkerBloc>().add(DeletePodcastEvent());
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

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<HomeTalkerBloc, HomeTalkerState>(
      listener: (context, state) {
        if (state.requestState == RequestState.loaded && _isPublishing) {
          Toasts.displayToast(AppTexts.podcastPublishedSuccessfully);
          _resetFields();
        }
        if (state.requestState == RequestState.error) {
          final error = state.errorMessage.toLowerCase();
          if (error.contains("socket") ||
              error.contains("network") ||
              error.contains("unavailable")) {
            Toasts.displayToast(AppTexts.noInternet);
          } else {
            Toasts.displayToast(state.errorMessage);
          }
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
          final error = state.errorMessageGetPodcast.toLowerCase();
          final isNetworkError = error.contains("socket") ||
              error.contains("network") ||
              error.contains("unavailable");

          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isNetworkError
                          ? Icons.wifi_off_rounded
                          : Icons.error_outline_rounded,
                      size: 64,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isNetworkError
                          ? AppTexts.noInternet
                          : state.errorMessageGetPodcast,
                      style: AppTextStyles.font16Black,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: 150,
                      child: CustomElevatedButton(
                        text: AppTexts.tryAgain,
                        onPressed: () {
                          context.read<HomeTalkerBloc>().add(GetPodcastEvent());
                          _loadEpisodes();
                        },
                        backgroundColor: AppColors.primary2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        bool hasPodcast = state.podcastModel?.podcastName?.isNotEmpty == true;

        return Scaffold(
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(kToolbarHeight),
            child: PodcastHeader(
              hasPodcast: hasPodcast,
              onEdit: () {},
              onDelete: _showDeleteDialog,
            ),
          ),
          body: hasPodcast
              ? CreateEpisodeBody(
                  contentType: _contentType,
                  selectedImage: _selectedImage,
                  selectedFile: _selectedFile,
                  titleController: _titleController,
                  descriptionController: _descriptionController,
                  driveLinkController: _driveLinkController,
                  isPublishing: _isPublishing,
                  onTypeChanged: (type) => setState(() {
                    _contentType = type;
                    _selectedFile = null;
                  }),
                  onPickImage: _pickImage,
                  onPickFile: _pickFile,
                  onDriveLinkChanged: (val) {
                    if (val.isNotEmpty &&
                        _contentType != ContentType.youtube &&
                        _contentType != ContentType.rss) {
                      setState(() => _selectedFile = null);
                    }
                  },
                  onPublish: () => state.podcastModel?.podcastCategory != null
                      ? _publish(state.podcastModel!.podcastCategory!)
                      : Toasts.displayToast(AppTexts.pleaseSelect),
                )
              : CreatePodcastBody(
                  selectedImage: _selectedImage,
                  titleController: _titleController,
                  descriptionController: _descriptionController,
                  selectedCategory: selectedCategory,
                  isPublishing: _isPublishing,
                  onPickImage: _pickImage,
                  onCategoryChanged: (val) =>
                      setState(() => selectedCategory = val),
                  onCreateChannel: () {
                    if (_selectedImage != null &&
                        _titleController.text.isNotEmpty &&
                        _descriptionController.text.isNotEmpty &&
                        selectedCategory != null) {
                      setState(() => _isPublishing = true);
                      context.read<HomeTalkerBloc>().add(
                        CreatePodcastEvent(
                          podcastModel: PodcastModel(
                            podcastImage: _selectedImage!.path,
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
        );
      },
    );
  }
}
