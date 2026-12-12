import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/helpers/save_image_cloudinary.dart';
import 'package:liste/core/monetization/creator_access.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/talker_flow/core/talker_chrome.dart';
import 'package:liste/screens/talker_flow/core/talker_nav.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_bloc.dart';
import 'package:liste/screens/talker_flow/inspiration_tab/data/studio_backup.dart';
import 'package:liste/screens/talker_flow/inspiration_tab/data/studio_draft.dart';
import 'package:liste/screens/talker_flow/inspiration_tab/data/studio_draft_store.dart';
import 'package:liste/screens/talker_flow/inspiration_tab/presentation/widgets/studio_drafts_list.dart';
import 'package:liste/screens/talker_flow/inspiration_tab/presentation/widgets/studio_episode_helpers.dart';
import 'package:liste/screens/talker_flow/inspiration_tab/presentation/widgets/studio_mixer.dart';
import 'package:liste/screens/talker_flow/inspiration_tab/presentation/widgets/studio_processing_overlay.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';
import 'package:liste/core/global/audio_handler_instance.dart';

class InspirationTab extends StatefulWidget {
  final void Function(String url, String title, {String? description})?
  onUploadSuccess;

  const InspirationTab({super.key, this.onUploadSuccess});

  @override
  State<InspirationTab> createState() => _InspirationTabState();
}

class _InspirationTabState extends State<InspirationTab>
    with SingleTickerProviderStateMixin {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final List<String> _selectedEffects = [];
  final _draftStore = StudioDraftStore();

  bool _isRecording = false;
  bool _isPaused = false;
  int _recordDuration = 0;
  Timer? _recordTimer;
  String? _lastRecordPath;
  String? _activeDraftId;
  List<StudioDraft> _drafts = [];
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
    unawaited(_loadDrafts());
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
    _notesController.dispose();
    _cancelToken?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadDrafts() async {
    await _draftStore.init();
    if (!mounted) return;
    setState(() => _drafts = _draftStore.getAll());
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
    if (!await File(path).exists()) return;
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

  void _startTimer() {
    _recordTimer?.cancel();
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _isPaused) return;
      setState(() => _recordDuration++);
    });
  }

  Future<void> _startRecording() async {
    if (_isRecording && _isPaused) {
      await _resumeRecording();
      return;
    }

    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      Toasts.displayToast('mic_perm_denied'.tr());
      return;
    }

    if (_lastRecordPath != null) {
      await _persistDraft(showToast: false);
    }

    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/record_${DateTime.now().millisecondsSinceEpoch}.m4a';

    try {
      await _stopPreview();

      // Pause podcast playback before recording on iOS.
      if (Platform.isIOS && audioHandler.playbackState.value.playing) {
        await audioHandler.pause();
      }

      await _recorder.start(const RecordConfig(), path: path);

      if (!mounted) return;

      setState(() {
        _isRecording = true;
        _isPaused = false;
        _recordDuration = 0;
        _lastRecordPath = null;
        _activeDraftId = null;
      });

      _pulseController.repeat(reverse: true);
      _startTimer();
    } catch (e) {
      Toasts.displayToast('${AppTexts.error}: $e');
    }
  }

  Future<void> _pauseRecording() async {
    if (!_isRecording || _isPaused) return;
    try {
      await _recorder.pause();
      _recordTimer?.cancel();
      _pulseController.stop();
      setState(() => _isPaused = true);
    } catch (e) {
      Toasts.displayToast('${AppTexts.error}: $e');
    }
  }

  Future<void> _resumeRecording() async {
    if (!_isRecording || !_isPaused) return;
    try {
      await _recorder.resume();
      _pulseController.repeat(reverse: true);
      _startTimer();
      setState(() => _isPaused = false);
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
          _isPaused = false;
          _lastRecordPath = path;
        });
        await _loadPreview(path);
        await _persistDraft(showToast: true);
      } else {
        setState(() {
          _isRecording = false;
          _isPaused = false;
        });
      }
    } catch (e) {
      setState(() {
        _isRecording = false;
        _isPaused = false;
      });
      Toasts.displayToast('${AppTexts.error}: $e');
    }
  }

  Future<StudioDraft?> _persistDraft({bool showToast = true}) async {
    final path = _lastRecordPath;
    if (path == null) return null;
    try {
      final existing = _drafts.where((d) => d.id == _activeDraftId);
      final draft = await _draftStore.save(
        id: _activeDraftId ?? const Uuid().v4(),
        sourcePath: path,
        title: _titleController.text.trim(),
        notes: _notesController.text.trim(),
        durationSeconds: _previewDuration?.inSeconds ?? _recordDuration,
        effects: List.of(_selectedEffects),
        createdAtMs: existing.isEmpty ? null : existing.first.createdAtMs,
      );
      if (!mounted) return draft;
      setState(() {
        _activeDraftId = draft.id;
        _lastRecordPath = draft.path;
        _drafts = _draftStore.getAll();
      });
      if (showToast) Toasts.displayToast(AppTexts.draftSaved);
      return draft;
    } catch (e) {
      Toasts.displayToast('${AppTexts.error}: $e');
      return null;
    }
  }

  Future<void> _loadDraft(StudioDraft draft) async {
    if (_isRecording) return;
    await _stopPreview();
    _titleController.text = draft.title;
    _notesController.text = draft.notes;
    setState(() {
      _activeDraftId = draft.id;
      _lastRecordPath = draft.path;
      _recordDuration = draft.durationSeconds;
      _selectedEffects
        ..clear()
        ..addAll(draft.effects);
    });
    await _loadPreview(draft.path);
  }

  Future<void> _deleteDraft(StudioDraft draft) async {
    if (_isRecording) return;
    if (_activeDraftId == draft.id) {
      await _stopPreview();
      setState(() {
        _activeDraftId = null;
        _lastRecordPath = null;
        _previewDuration = null;
      });
    }
    await _draftStore.delete(draft.id);
    if (!mounted) return;
    setState(() => _drafts = _draftStore.getAll());
  }

  void _insertPrompt(String text) {
    final current = _notesController.text;
    final spacer = current.isEmpty || current.endsWith('\n') ? '' : '\n';
    final next = '$current$spacer$text';
    _notesController.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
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

    var publishedCount = 0;
    try {
      publishedCount = context.read<PodcastBloc>().state.published.length;
    } catch (_) {}
    if (!CreatorAccess.guardEpisode(
      context,
      publishedCount: publishedCount,
      isRss: false,
    )) {
      return;
    }

    await _stopPreview();
    await _persistDraft(showToast: false);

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
      final notes = _notesController.text.trim();
      widget.onUploadSuccess?.call(
        url,
        title,
        description: notes.isEmpty ? null : notes,
      );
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

    if (_selectedEffects.contains(cloudinaryEffect)) {
      setState(() => _selectedEffects.remove(cloudinaryEffect));
      return;
    }

    setState(() => _selectedEffects.add(cloudinaryEffect));
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  Future<void> _onPrimaryRecordTap() async {
    if (_isRecording) {
      if (_isPaused) {
        await _resumeRecording();
      } else {
        await _pauseRecording();
      }
    } else {
      await _startRecording();
    }
  }

  Future<void> _onStageTap() async {
    if (_isRecording) {
      if (_isPaused) {
        await _resumeRecording();
      } else {
        await _pauseRecording();
      }
    } else if (_lastRecordPath != null) {
      await _togglePreviewPlayback();
    } else {
      await _startRecording();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final dockClearance = TalkerBottomNavBar.clearance(bottomPad);
    final hasTake = _lastRecordPath != null && !_isRecording;

    return Scaffold(
      backgroundColor: HomePageTheme.canvas,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                _StudioTopBar(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      8,
                      20,
                      dockClearance + 210,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GestureDetector(
                          onTap: _onStageTap,
                          child: _RecordStage(
                            isRecording: _isRecording,
                            isPaused: _isPaused,
                            durationLabel: _formatDuration(_recordDuration),
                            pulse: _pulseController,
                            hasTake: _lastRecordPath != null,
                          ),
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
                              borderSide: BorderSide(
                                color: HomePageTheme.inkPrimary,
                                width: 1.4,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        StudioEpisodeHelpers(
                          notesController: _notesController,
                          enabled: !_isUploading,
                          onInsertPrompt: _insertPrompt,
                        ),
                        const SizedBox(height: 24),
                        StudioDraftsList(
                          drafts: _drafts,
                          activeId: _activeDraftId,
                          formatDuration: _formatDuration,
                          onSelect: _loadDraft,
                          onDelete: _deleteDraft,
                        ),
                        if (_drafts.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () async {
                              if (!CreatorAccess.isPremium(context)) {
                                CreatorAccess.openPaywall(context);
                                return;
                              }
                              final n = await StudioBackup.backupDrafts(
                                _drafts,
                              );
                              if (!mounted) return;
                              Toasts.displayToast(
                                AppTexts.premiumBackupDone(n),
                              );
                            },
                            icon: const Icon(Icons.cloud_upload_outlined),
                            label: Text(AppTexts.premiumBackup),
                          ),
                        ],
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
              child: _buildBottomActions(hasTake: hasTake),
            ),
            if (_isUploading) StudioProcessingOverlay(onCancel: _cancelUpload),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActions({required bool hasTake}) {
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
          if (hasTake) ...[_buildPreviewBar(), const SizedBox(height: 12)],
          if (_isRecording)
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    label: _isPaused
                        ? AppTexts.resumeRecording
                        : AppTexts.pauseRecording,
                    icon: _isPaused
                        ? Icons.play_arrow_rounded
                        : Icons.pause_rounded,
                    color: HomePageTheme.inkPrimary,
                    onTap: _onPrimaryRecordTap,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionButton(
                    label:
                        '${AppTexts.recording} (${_formatDuration(_recordDuration)})',
                    icon: Icons.stop_rounded,
                    color: const Color(0xFFC44536),
                    onTap: _stopRecording,
                  ),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    label: _lastRecordPath != null
                        ? AppTexts.recordAnotherTake
                        : AppTexts.startStudioRecording,
                    icon: Icons.mic_rounded,
                    color: HomePageTheme.inkPrimary,
                    onTap: _startRecording,
                  ),
                ),
                if (hasTake) ...[
                  const SizedBox(width: 10),
                  _buildIconAction(
                    icon: Icons.save_outlined,
                    tooltip: AppTexts.saveDraft,
                    onTap: () => _persistDraft(showToast: true),
                  ),
                  const SizedBox(width: 10),
                  _buildIconAction(
                    icon: Icons.check_rounded,
                    tooltip: AppTexts.masterPublish,
                    onTap: _uploadAndRedirect,
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: HomePageTheme.canvas),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: HomePageTheme.canvas,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIconAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: HomePageTheme.inkPrimary,
              borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
            ),
            child: Icon(icon, color: HomePageTheme.canvas),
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
                color: HomePageTheme.surfaceMuted,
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
                      color: HomePageTheme.inkPrimary,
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
                        activeColor: HomePageTheme.inkPrimary,
                        inactiveColor: HomePageTheme.hairline,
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
}

class _StudioTopBar extends StatelessWidget {
  const _StudioTopBar();

  @override
  Widget build(BuildContext context) {
    return TalkerPageHeader(
      icon: Icons.mic_rounded,
      title: AppTexts.podcastStudio,
      subtitle: AppTexts.startStudioRecording,
    );
  }
}

class _RecordStage extends StatelessWidget {
  const _RecordStage({
    required this.isRecording,
    required this.isPaused,
    required this.durationLabel,
    required this.pulse,
    required this.hasTake,
  });

  final bool isRecording;
  final bool isPaused;
  final String durationLabel;
  final AnimationController pulse;
  final bool hasTake;

  @override
  Widget build(BuildContext context) {
    final live = isRecording && !isPaused;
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
              final scale = live ? 1 + (pulse.value * 0.08) : 1.0;
              return Transform.scale(scale: scale, child: child);
            },
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isRecording
                    ? (isPaused
                          ? HomePageTheme.inkPrimary
                          : const Color(0xFFC44536))
                    : HomePageTheme.inkPrimary,
              ),
              child: Icon(
                isRecording
                    ? (isPaused
                          ? Icons.play_arrow_rounded
                          : Icons.pause_rounded)
                    : hasTake
                    ? Icons.check_rounded
                    : Icons.mic_none_rounded,
                color: HomePageTheme.canvas,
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
                ? (isPaused ? AppTexts.recordingPaused : AppTexts.recording)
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
          if (live) ...[const SizedBox(height: 20), const _WaveBars()],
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
                color: HomePageTheme.inkPrimary.withValues(
                  alpha: 0.45 + phase * 0.45,
                ),
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        );
      },
    );
  }
}
