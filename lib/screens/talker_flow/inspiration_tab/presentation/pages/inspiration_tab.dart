import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/helpers/save_image_cloudinary.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/talker_flow/core/talker_nav.dart';
import 'package:liste/screens/talker_flow/inspiration_tab/presentation/widgets/studio_mixer.dart';
import 'package:liste/screens/talker_flow/inspiration_tab/presentation/widgets/studio_processing_overlay.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

class InspirationTab extends StatefulWidget {
  final Function(String url, String topic)? onUploadSuccess;

  const InspirationTab({super.key, this.onUploadSuccess});

  @override
  State<InspirationTab> createState() => _InspirationTabState();
}

class _InspirationTabState extends State<InspirationTab>
    with SingleTickerProviderStateMixin {
  final TextEditingController _titleController = TextEditingController();
  final List<String> _selectedEffects = [];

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
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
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
    _titleController.dispose();
    _cancelToken?.cancel();
    _pulseController.dispose();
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

  Future<void> _startRecording() async {
    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      Toasts.displayToast('mic_perm_denied'.tr());
      return;
    }

    final dir = await getTemporaryDirectory();
    final path =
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
      _pulseController.repeat(reverse: true);

      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _recordDuration++);
      });
    } catch (e) {
      Toasts.displayToast('${AppTexts.error}: $e');
    }
  }

  Future<void> _stopRecording() async {
    try {
      final path = await _recorder.stop();
      _recordTimer?.cancel();
      _pulseController
        ..stop()
        ..reset();

      if (path != null) {
        setState(() {
          _isRecording = false;
          _lastRecordPath = path;
        });
        await _loadPreview(path);
        Toasts.displayToast(AppTexts.recordingSaved);
      } else {
        setState(() => _isRecording = false);
      }
    } catch (e) {
      setState(() => _isRecording = false);
      Toasts.displayToast('${AppTexts.error}: $e');
    }
  }

  void _cancelUpload() {
    if (_cancelToken != null && !_cancelToken!.isCancelled) {
      _cancelToken!.cancel('User cancelled upload');
      setState(() => _isUploading = false);
      Toasts.displayToast('upload_cancelled'.tr());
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
      var url = await CloudinaryService.uploadAudio(
        _lastRecordPath!,
        cancelToken: _cancelToken,
      );

      if (_selectedEffects.isNotEmpty) {
        url = CloudinaryService.applyAudioTransformations(
          url,
          _selectedEffects,
        );
      }

      Toasts.displayToast('upload_success'.tr());
      final title = _titleController.text.trim().isEmpty
          ? AppTexts.podcastStudio
          : _titleController.text.trim();
      widget.onUploadSuccess?.call(url, title);
    } catch (e) {
      if (e is DioException && CancelToken.isCancel(e)) return;
      Toasts.displayToast('${AppTexts.error}: $e');
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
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
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  Future<void> _onToggleRecord() async {
    if (_isRecording) {
      await _stopRecording();
    } else {
      await _startRecording();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final dockClearance = TalkerBottomNavBar.clearance(bottomPad);

    return Scaffold(
      backgroundColor: HomePageTheme.canvas,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                const _StudioTopBar(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      8,
                      20,
                      dockClearance + 150,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _RecordStage(
                          isRecording: _isRecording,
                          durationLabel: _formatDuration(_recordDuration),
                          pulse: _pulseController,
                          hasTake: _lastRecordPath != null,
                        ),
                        const SizedBox(height: 24),
                        TextField(
                          controller: _titleController,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: HomePageTheme.inkPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: AppTexts.title,
                            hintStyle: TextStyle(color: HomePageTheme.inkMuted),
                            filled: true,
                            fillColor: HomePageTheme.surface,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: HomePageTheme.hairline,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: HomePageTheme.hairline,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                color: AppColors.primary2,
                                width: 1.4,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          AppTexts.montageEnhancements,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: HomePageTheme.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          AppTexts.polishAudioOneTap,
                          style: TextStyle(
                            fontSize: 12,
                            color: HomePageTheme.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 14),
                        StudioMixer(
                          selectedEffects: _selectedEffects,
                          onToggleEffect: _toggleEffect,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              bottom: dockClearance - 8,
              left: 0,
              right: 0,
              child: _buildBottomActions(),
            ),
            if (_isUploading) StudioProcessingOverlay(onCancel: _cancelUpload),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActions() {
    final baseColor = HomePageTheme.canvas;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            baseColor.withValues(alpha: 0),
            baseColor.withValues(alpha: HomePageTheme.isDark ? 0.75 : 0.92),
            baseColor,
          ],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_lastRecordPath != null && !_isRecording) ...[
            _buildPreviewBar(),
            const SizedBox(height: 14),
          ],
          Row(
            children: [
              Expanded(
                child: _buildMainRecordButton(onToggleRecord: _onToggleRecord),
              ),
              if (_lastRecordPath != null && !_isRecording) ...[
                const SizedBox(width: 12),
                _buildPublishButton(),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMainRecordButton({required VoidCallback onToggleRecord}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onToggleRecord,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            gradient: _isRecording
                ? null
                : const LinearGradient(
                    colors: [AppColors.primary, AppColors.primary2],
                  ),
            color: _isRecording ? Colors.redAccent : null,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: (_isRecording ? Colors.redAccent : AppColors.primary2)
                    .withValues(alpha: 0.32),
                blurRadius: 16,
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
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  _isRecording
                      ? '${AppTexts.recording} (${_formatDuration(_recordDuration)})'
                      : _lastRecordPath != null
                          ? AppTexts.recordAnotherTake
                          : AppTexts.startStudioRecording,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewBar() {
    final totalMs = _previewDuration?.inMilliseconds ?? 0;
    final progress = totalMs > 0
        ? (_previewPosition.inMilliseconds / totalMs).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HomePageTheme.hairline),
        boxShadow: HomePageTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppTexts.previewRecording,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 10),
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
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 6,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 14,
                        ),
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
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                            color: HomePageTheme.inkMuted,
                          ),
                        ),
                        Text(
                          _formatDuration(
                            _previewDuration?.inSeconds ?? _recordDuration,
                          ),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                            color: HomePageTheme.inkMuted,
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
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _uploadAndRedirect,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primary, AppColors.primary2],
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary2.withValues(alpha: 0.35),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(Icons.check_rounded, color: Colors.white),
        ),
      ),
    );
  }
}

class _StudioTopBar extends StatelessWidget {
  const _StudioTopBar();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.primary2],
              ),
            ),
            child: const Icon(Icons.mic_rounded, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppTexts.podcastStudio,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: HomePageTheme.inkPrimary,
                  ),
                ),
                Text(
                  AppTexts.startStudioRecording,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: HomePageTheme.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecordStage extends StatelessWidget {
  const _RecordStage({
    required this.isRecording,
    required this.durationLabel,
    required this.pulse,
    required this.hasTake,
  });

  final bool isRecording;
  final String durationLabel;
  final AnimationController pulse;
  final bool hasTake;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: HomePageTheme.hairline),
        boxShadow: HomePageTheme.cardShadow,
      ),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: pulse,
            builder: (context, child) {
              final scale = isRecording ? 1 + (pulse.value * 0.08) : 1.0;
              return Transform.scale(
                scale: scale,
                child: child,
              );
            },
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: isRecording
                      ? [Colors.redAccent, const Color(0xFFE53935)]
                      : const [AppColors.primary, AppColors.primary2],
                ),
                boxShadow: [
                  BoxShadow(
                    color: (isRecording ? Colors.redAccent : AppColors.primary2)
                        .withValues(alpha: 0.35),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(
                isRecording
                    ? Icons.graphic_eq_rounded
                    : hasTake
                        ? Icons.check_rounded
                        : Icons.mic_none_rounded,
                color: Colors.white,
                size: 48,
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            durationLabel,
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
              color: HomePageTheme.inkPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isRecording
                ? AppTexts.recording
                : hasTake
                    ? AppTexts.recordingSaved
                    : AppTexts.startStudioRecording,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: HomePageTheme.inkMuted,
            ),
          ),
          if (isRecording) ...[
            const SizedBox(height: 20),
            const _WaveBars(),
          ],
        ],
      ),
    );
  }
}

class _WaveBars extends StatefulWidget {
  const _WaveBars();

  @override
  State<_WaveBars> createState() => _WaveBarsState();
}

class _WaveBarsState extends State<_WaveBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(9, (i) {
            final phase = (math.sin((_controller.value * math.pi) + i) + 1) / 2;
            final height = 8.0 + phase * 28;
            return Container(
              width: 4,
              height: height,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: AppColors.primary2.withValues(alpha: 0.55 + phase * 0.35),
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        );
      },
    );
  }
}
