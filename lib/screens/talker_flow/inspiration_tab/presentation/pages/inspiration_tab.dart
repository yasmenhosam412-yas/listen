import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/api_consts.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../../../../../core/helpers/save_image_cloudinary.dart';
import '../widgets/full_script_card.dart';
import '../widgets/mixer_header.dart';
import '../widgets/studio_assistant_chat.dart';
import '../widgets/studio_hero_card.dart';
import '../widgets/studio_mixer.dart';
import '../widgets/studio_processing_overlay.dart';
import '../widgets/suggestions_list.dart';

class InspirationTab extends StatefulWidget {
  final Function(String url, String topic)? onUploadSuccess;

  const InspirationTab({super.key, this.onUploadSuccess});

  @override
  State<InspirationTab> createState() => _InspirationTabState();
}

class _InspirationTabState extends State<InspirationTab> {
  late String _currentObject;
  final List<String> _selectedEffects = [];
  String _aiTranscript = "";
  bool _isGeneratingAI = false;
  final TextEditingController _topicController = TextEditingController();

  bool _isRecording = false;
  int _recordDuration = 0;
  Timer? _recordTimer;
  String? _lastRecordPath;
  bool _isUploading = false;
  CancelToken? _cancelToken;
  bool _isPreviewPlaying = false;
  Duration _previewPosition = Duration.zero;
  Duration? _previewDuration;
  StreamSubscription<PlayerState>? _previewStateSub;
  StreamSubscription<Duration>? _previewPositionSub;
  StreamSubscription<Duration?>? _previewDurationSub;

  final _recorder = AudioRecorder();
  final _previewPlayer = AudioPlayer();

  final List<String> _objects = [
    "topic_ai",
    "topic_oceans",
    "topic_self_improvement",
    "topic_history",
    "topic_space",
    "topic_minimalism",
    "topic_mental_health",
    "topic_gaming",
  ];

  final List<String> _suggestions = [
    "suggest_ai",
    "suggest_oceans",
    "suggest_mental_health",
    "suggest_space",
    "suggest_gaming",
    "suggest_minimalism",
  ];

  @override
  void initState() {
    super.initState();
    _currentObject = _objects[Random().nextInt(_objects.length)].tr();
    _topicController.text = _currentObject;
    _previewStateSub = _previewPlayer.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() => _isPreviewPlaying = state.playing);
      if (state.processingState == ProcessingState.completed) {
        _previewPlayer.seek(Duration.zero);
        _previewPlayer.pause();
      }
    });
    _previewPositionSub = _previewPlayer.positionStream.listen((position) {
      if (!mounted) return;
      setState(() => _previewPosition = position);
    });
    _previewDurationSub = _previewPlayer.durationStream.listen((duration) {
      if (!mounted) return;
      setState(() => _previewDuration = duration);
    });
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _previewStateSub?.cancel();
    _previewPositionSub?.cancel();
    _previewDurationSub?.cancel();
    _previewPlayer.dispose();
    _recorder.dispose();
    _topicController.dispose();
    _cancelToken?.cancel();
    super.dispose();
  }

  Future<void> _stopPreview() async {
    await _previewPlayer.stop();
    if (mounted) {
      setState(() {
        _previewPosition = Duration.zero;
        _previewDuration = null;
        _isPreviewPlaying = false;
      });
    }
  }

  Future<void> _loadPreview(String path) async {
    await _stopPreview();
    await _previewPlayer.setFilePath(path);
  }

  Future<void> _togglePreviewPlayback() async {
    if (_lastRecordPath == null) return;

    if (_previewPlayer.processingState == ProcessingState.idle) {
      await _previewPlayer.setFilePath(_lastRecordPath!);
    }

    if (_previewPlayer.playing) {
      await _previewPlayer.pause();
    } else {
      await _previewPlayer.play();
    }
  }

  void _seekPreview(double value) {
    final duration = _previewDuration;
    if (duration == null || duration.inMilliseconds == 0) return;
    _previewPlayer.seek(
      Duration(milliseconds: (value * duration.inMilliseconds).round()),
    );
  }

  void _generateNewObject() {
    setState(() {
      _currentObject = _objects[Random().nextInt(_objects.length)].tr();
      _topicController.text = _currentObject;
    });
  }

  Future<void> _generateAITranscript() async {
    if (_isGeneratingAI) return;

    setState(() => _isGeneratingAI = true);

    try {
      final dio = Dio();

      final prompt = "ai_script_prompt".tr(
        namedArgs: {
          'topic': _topicController.text,
          'lang': context.locale.languageCode == 'ar'
              ? "العربية الفصحى الحديثة"
              : "Modern Standard English",
        },
      );

      final response = await dio.post(
        'https://generativelanguage.googleapis.com/v1/models/gemini-2.0-flash:generateContent?key=${ApiConsts.geminiApiKey}',
        data: {
          "contents": [
            {
              "role": "user",
              "parts": [
                {"text": prompt},
              ],
            },
          ],
        },
      );

      final text =
          response.data['candidates']?[0]?['content']?['parts']?[0]?['text'];

      setState(() {
        _aiTranscript = text ?? AppTexts.noDataReceived;
      });
    } on DioException catch (e) {
      if (e.response?.statusCode == 429 ||
          e.message?.contains("429") == true ||
          e.response?.data.toString().contains("RATE_LIMIT_EXCEEDED") == true) {
        Toasts.displayToast(AppTexts.rateLimitExceeded);
      } else {
        Toasts.displayToast("${AppTexts.error}: ${e.message}");
      }
    } catch (e) {
      Toasts.displayToast("${AppTexts.error}: $e");
    } finally {
      setState(() => _isGeneratingAI = false);
    }
  }

  Future<void> _startRecording() async {
    final status = await Permission.microphone.request();

    if (!status.isGranted) {
      Toasts.displayToast("mic_perm_denied".tr());
      return;
    }

    Directory dir = await getTemporaryDirectory();
    String path =
        '${dir.path}/record_${DateTime.now().millisecondsSinceEpoch}.m4a';

    try {
      await _stopPreview();
      await _recorder.start(const RecordConfig(), path: path);

      setState(() {
        _isRecording = true;
        _recordDuration = 0;
        _lastRecordPath = null;
        _selectedEffects.clear();
      });

      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        setState(() => _recordDuration++);
      });
    } catch (e) {
      Toasts.displayToast("${AppTexts.error}: $e");
    }
  }

  void _startModalTicker(StateSetter setModalState) {
    Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isRecording) {
        timer.cancel();
        return;
      }

      if (!mounted) {
        timer.cancel();
        return;
      }

      setModalState(() {});
    });
  }

  Future<void> _stopRecording() async {
    try {
      final path = await _recorder.stop();

      if (path != null) {
        _recordTimer?.cancel();

        setState(() {
          _isRecording = false;
          _lastRecordPath = path;
        });

        await _loadPreview(path);
        Toasts.displayToast(AppTexts.recordingSaved);
      }
    } catch (e) {
      Toasts.displayToast("${AppTexts.error}: $e");
    }
  }

  void _cancelUpload() {
    if (_cancelToken != null && !_cancelToken!.isCancelled) {
      _cancelToken!.cancel("User cancelled upload");
      setState(() => _isUploading = false);
      Toasts.displayToast("upload_cancelled".tr());
    }
  }

  Future<void> _uploadAndRedirect() async {
    if (_lastRecordPath == null) return;

    await _stopPreview();

    setState(() {
      _isUploading = true;
      _cancelToken = CancelToken();
    });

    try {
      String url = await CloudinaryService.uploadAudio(
        _lastRecordPath!,
        cancelToken: _cancelToken,
      );

      if (_selectedEffects.isNotEmpty) {
        url = CloudinaryService.applyAudioTransformations(
          url,
          _selectedEffects,
        );
      }

      Toasts.displayToast("upload_success".tr());
      if (widget.onUploadSuccess != null) {
        widget.onUploadSuccess!(url, _topicController.text);
      }
    } catch (e) {
      if (e is DioException && CancelToken.isCancel(e)) return;
      Toasts.displayToast("${AppTexts.error}: $e");
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _applyMagicMontage() {
    if (_lastRecordPath == null) {
      Toasts.displayToast(AppTexts.recordFirst);
      return;
    }
    setState(() {
      _selectedEffects.clear();
      _selectedEffects.addAll([
        "e_volume:max,e_volume:10",
        "e_pitch:-8,e_volume:30",
        "e_accelerate:5",
      ]);
    });
    Toasts.displayToast(AppTexts.magicMontageApplied);
  }

  void _toggleEffect(String cloudinaryEffect) {
    if (_lastRecordPath == null) {
      Toasts.displayToast(AppTexts.recordFirst);
      return;
    }

    setState(() {
      if (_selectedEffects.contains(cloudinaryEffect)) {
        _selectedEffects.remove(cloudinaryEffect);
      } else {
        _selectedEffects.add(cloudinaryEffect);
      }
    });
  }

  String _formatDuration(int seconds) {
    int minutes = seconds ~/ 60;
    int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  void _openChatAssistant() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.6,
        maxChildSize: 0.95,
        builder: (_, controller) => StudioAssistantChat(
          initialTopic: _topicController.text,
          onApplyScript: (script) {
            setState(() {
              _aiTranscript = script;
            });
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  void _showFullScriptModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return DraggableScrollableSheet(
            initialChildSize: 0.8,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            builder: (_, controller) => Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 24),

                  Row(
                    children: [
                      Text(
                        AppTexts.fullEpisodeScript,
                        style: AppTextStyles.font16Black.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),

                  const Divider(),

                  Expanded(
                    child: ListView(
                      controller: controller,
                      children: [
                        Text(
                          _aiTranscript,
                          style: const TextStyle(
                            fontSize: 18,
                            height: 1.8,
                            color: Colors.black87,
                          ),
                          textAlign: context.locale.languageCode == 'ar'
                              ? TextAlign.right
                              : TextAlign.left,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  _buildMainRecordButton(
                    onToggleRecord: () async {
                      if (_isRecording) {
                        await _stopRecording();
                      } else {
                        await _startRecording();
                        _startModalTicker(setModalState);
                      }

                      setModalState(() {});
                      setState(() {});
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: theme.scaffoldBackgroundColor,
        centerTitle: false,
        title: Text(
          AppTexts.podcastStudio,
          style:
              (isDark ? AppTextStyles.font14White : AppTextStyles.font16Black)
                  .copyWith(fontWeight: FontWeight.w900, fontSize: 22),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16,left: 16),
            decoration: BoxDecoration(
              color: AppColors.primary2.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: _openChatAssistant,
              icon: const Icon(Icons.auto_awesome, color: AppColors.primary2),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 150),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StudioHeroCard(
                  currentObject: _currentObject,
                  onRefresh: _generateNewObject,
                  topicController: _topicController,
                  onOpenAssistant: _openChatAssistant,
                  onChanged: (val) => setState(() => _currentObject = val),
                ),
                const SizedBox(height: 32),
                SuggestionsList(
                  suggestions: _suggestions,
                  selectedTopic: _currentObject,
                  onTopicSelected: (val) {
                    setState(() {
                      _topicController.text = val;
                      _currentObject = val;
                    });
                  },
                ),
                const SizedBox(height: 32),
                MixerHeader(
                  isGenerating: _isGeneratingAI,
                  onGenerate: _generateAITranscript,
                  onApplyMagicMontage: _applyMagicMontage,
                ),
                const SizedBox(height: 16),
                FullScriptCard(
                  aiTranscript: _aiTranscript,
                  isGeneratingAI: _isGeneratingAI,
                  onGenerate: _generateAITranscript,
                  onReadFull: _showFullScriptModal,
                ),
                const SizedBox(height: 32),
                StudioMixer(
                  selectedEffects: _selectedEffects,
                  onToggleEffect: _toggleEffect,
                  onMagicMontage: _applyMagicMontage,
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _buildBottomActions(),
          ),
          if (_isUploading) StudioProcessingOverlay(onCancel: _cancelUpload),
        ],
      ),
    );
  }

  Widget _buildBottomActions() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = Theme.of(context).scaffoldBackgroundColor;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            baseColor.withValues(alpha: 0),
            baseColor.withValues(alpha: isDark ? 0.75 : 0.9),
            baseColor,
          ],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_lastRecordPath != null && !_isRecording) ...[
            _buildPreviewBar(),
            const SizedBox(height: 16),
          ],
          Row(
            children: [
              Expanded(
                child: _buildMainRecordButton(
                  onToggleRecord:
                      _isRecording ? _stopRecording : _startRecording,
                ),
              ),
              if (_lastRecordPath != null && !_isRecording) ...[
                const SizedBox(width: 16),
                _buildPublishButton(),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMainRecordButton({required VoidCallback onToggleRecord}) {
    return InkWell(
      onTap: onToggleRecord,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: _isRecording ? Colors.redAccent : AppColors.primary2,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: (_isRecording ? Colors.redAccent : AppColors.primary2)
                  .withValues(alpha: 0.3),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Text(
              _isRecording
                  ? "${AppTexts.recording} (${_formatDuration(_recordDuration)})"
                  : _lastRecordPath != null
                      ? AppTexts.recordAnotherTake
                      : AppTexts.startStudioRecording,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);
    final totalMs = _previewDuration?.inMilliseconds ?? 0;
    final progress = totalMs > 0
        ? (_previewPosition.inMilliseconds / totalMs).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.primary2.withValues(alpha: 0.25),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppTexts.previewRecording,
            style: AppTextStyles.font14Black.copyWith(
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Material(
                color: AppColors.primary2.withValues(alpha: 0.12),
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: _togglePreviewPlayback,
                  customBorder: const CircleBorder(),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Icon(
                      _isPreviewPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: AppColors.primary2,
                      size: 28,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 4,
                        thumbShape:
                            const RoundSliderThumbShape(enabledThumbRadius: 6),
                        overlayShape:
                            const RoundSliderOverlayShape(overlayRadius: 14),
                      ),
                      child: Slider(
                        value: progress,
                        onChanged: totalMs > 0 ? _seekPreview : null,
                        activeColor: AppColors.primary2,
                        inactiveColor:
                            AppColors.primary2.withValues(alpha: 0.2),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _formatDuration(_previewPosition.inSeconds),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          _formatDuration(
                            (_previewDuration?.inSeconds ?? _recordDuration),
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.hintColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPublishButton() {
    return InkWell(
      onTap: _uploadAndRedirect,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.rocket_launch_rounded, color: Colors.white),
      ),
    );
  }
}
