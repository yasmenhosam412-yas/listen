import 'dart:async';
import 'dart:math';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/api_consts.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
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
  String _currentObject = "الذكاء الاصطناعي في حياتنا";
  final List<String> _selectedEffects = [];
  String _aiTranscript = "";
  bool _isGeneratingAI = false;
  final TextEditingController _topicController = TextEditingController();

  // Recording states
  bool _isRecording = false;
  int _recordDuration = 0;
  Timer? _recordTimer;
  String? _lastRecordPath;
  bool _isUploading = false;
  CancelToken? _cancelToken;

  final _recorder = AudioRecorder();
  final List<String> _objects = [
    "الذكاء الاصطناعي في حياتنا",
    "أسرار المحيطات العميقة",
    "تطوير الذات والإنتاجية",
    "تاريخ الحضارات المفقودة",
    "مستقبل السفر عبر الفضاء",
    "أسلوب الحياة البسيط",
    "أهمية الصحة النفسية",
    "عالم الألعاب الإلكترونية",
  ];

  final List<String> _suggestions = [
    "مستقبل الذكاء الاصطناعي",
    "أسرار أعماق البحار",
    "الصحة النفسية",
    "استعمار الفضاء",
    "الألعاب الكلاسيكية",
    "أسلوب الحياة البسيط",
  ];

  @override
  void initState() {
    super.initState();
    _topicController.text = _currentObject;
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _recorder.dispose();
    _topicController.dispose();
    _cancelToken?.cancel();
    super.dispose();
  }

  void _generateNewObject() {
    setState(() {
      _currentObject = _objects[Random().nextInt(_objects.length)];
      _topicController.text = _currentObject;
    });
  }

  Future<void> _generateAITranscript() async {
    if (_isGeneratingAI) return;

    setState(() => _isGeneratingAI = true);

    try {
      final dio = Dio();

      final prompt =
          """
أنت كاتب محتوى محترف لبودكاست.

الموضوع: ${_topicController.text}

اكتب سكريبت كامل للحلقة (Full Episode Script) يتكون من:
1. مقدمة مثيرة (Hook)
2. عرض الفكرة
3. تحليل أو قصة
4. نصائح
5. خاتمة + CTA

اللغة: العربية الفصحى الحديثة
""";

      final response = await dio.post(
        'https://generativelanguage.googleapis.com/v1/models/gemini-2.5-flash:generateContent?key=${ApiConsts.geminiApiKey}',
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
        _aiTranscript = text ?? "No response from AI";
      });
    } on DioException catch (e) {
      if (e.response?.statusCode == 429 ||
          e.message?.contains("429") == true ||
          e.response?.data.toString().contains("RATE_LIMIT_EXCEEDED") == true) {
        Toasts.displayToast(AppTexts.rateLimitExceeded);
      } else {
        Toasts.displayToast("Gemini Error: ${e.message}");
      }
    } catch (e) {
      Toasts.displayToast("Gemini Error: $e");
    } finally {
      setState(() => _isGeneratingAI = false);
    }
  }

  Future<void> _startRecording() async {
    final status = await Permission.microphone.request();

    if (!status.isGranted) {
      Toasts.displayToast("Microphone permission denied");
      return;
    }

    Directory dir = await getTemporaryDirectory();
    String path =
        '${dir.path}/record_${DateTime.now().millisecondsSinceEpoch}.m4a';

    try {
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
      Toasts.displayToast("Record Error: $e");
    }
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

        Toasts.displayToast(AppTexts.recordingSaved);
      }
    } catch (e) {
      Toasts.displayToast("Stop Error: $e");
    }
  }

  void _cancelUpload() {
    if (_cancelToken != null && !_cancelToken!.isCancelled) {
      _cancelToken!.cancel("User cancelled upload");
      setState(() => _isUploading = false);
      Toasts.displayToast("Upload cancelled");
    }
  }

  Future<void> _uploadAndRedirect() async {
    if (_lastRecordPath == null) return;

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

      Toasts.displayToast("Mastered Mix Uploaded Successfully!");
      if (widget.onUploadSuccess != null) {
        widget.onUploadSuccess!(url, _topicController.text);
      }
    } catch (e) {
      if (e is DioException && CancelToken.isCancel(e)) return;
      Toasts.displayToast("Upload Failed: $e");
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
              decoration: const BoxDecoration(
                color: Colors.white,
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
                          textAlign: TextAlign.right,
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
                        // Sync modal UI during recording
                        Timer.periodic(const Duration(seconds: 1), (timer) {
                          if (!_isRecording) {
                            timer.cancel();
                          } else {
                            if (context.mounted) setModalState(() {});
                          }
                        });
                      }
                      setModalState(() {});
                      setState(() {}); // Update background too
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
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        surfaceTintColor: Colors.white,
        backgroundColor: Colors.white,
        centerTitle: false,
        title: Text(
          AppTexts.podcastStudio,
          style: AppTextStyles.font16Black.copyWith(
            fontWeight: FontWeight.w900,
            fontSize: 22,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: AppColors.primary2.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: _openChatAssistant,
              icon: const Icon(
                Icons.auto_awesome,
                color: AppColors.primary2,
                size: 20,
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                StudioHeroCard(
                  topicController: _topicController,
                  onGenerateNewObject: _generateNewObject,
                  onOpenAssistant: _openChatAssistant,
                  onChanged: (val) => setState(() => _currentObject = val),
                ),
                const SizedBox(height: 16),
                SuggestionsList(
                  suggestions: _suggestions,
                  selectedTopic: _topicController.text,
                  onTopicSelected: (topic) {
                    setState(() {
                      _topicController.text = topic;
                      _currentObject = topic;
                    });
                  },
                ),
                const SizedBox(height: 28),
                FullScriptCard(
                  aiTranscript: _aiTranscript,
                  isGeneratingAI: _isGeneratingAI,
                  onGenerate: _generateAITranscript,
                  onReadFull: _showFullScriptModal,
                ),
                const SizedBox(height: 32),
                MixerHeader(onApplyMagicMontage: _applyMagicMontage),
                const SizedBox(height: 16),
                StudioMixer(
                  selectedEffects: _selectedEffects,
                  onToggleEffect: _toggleEffect,
                ),
                const SizedBox(height: 160),
              ],
            ),
          ),
          if (_isUploading) 
             StudioProcessingOverlay(onCancel: _cancelUpload),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!_isRecording && _lastRecordPath != null) _buildActionButtons(),
            _buildMainRecordButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _isUploading ? null : _uploadAndRedirect,
        icon: const Icon(Icons.rocket_launch, size: 20),
        label: Text(
          (_selectedEffects.isEmpty
                  ? AppTexts.uploadClean
                  : AppTexts.masterPublish)
              .toUpperCase(),
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary2,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 8,
          shadowColor: AppColors.primary2.withValues(alpha: 0.4),
        ),
      ),
    );
  }

  Widget _buildMainRecordButton({VoidCallback? onToggleRecord}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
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
      child: ElevatedButton(
        onPressed: onToggleRecord ??
            (_isUploading
                ? null
                : (_isRecording ? _stopRecording : _startRecording)),
        style: ElevatedButton.styleFrom(
          backgroundColor: _isRecording ? Colors.redAccent : Colors.white,
          foregroundColor: _isRecording ? Colors.white : AppColors.primary2,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: _isRecording ? Colors.transparent : AppColors.primary2,
              width: 2,
            ),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
              size: 28,
            ),
            const SizedBox(width: 12),
            Text(
              _isRecording
                  ? "${AppTexts.recording} (${_formatDuration(_recordDuration)})"
                  : (_lastRecordPath != null
                        ? AppTexts.recordAnotherTake.toUpperCase()
                        : AppTexts.startStudioRecording.toUpperCase()),
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 1.1,
                fontSize: 14,
                color: _isRecording ? Colors.white : AppColors.primary2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
