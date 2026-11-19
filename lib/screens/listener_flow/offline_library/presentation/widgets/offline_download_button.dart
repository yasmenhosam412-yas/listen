import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/monetization/premium_state.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/offline_library_cubit.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/offline_library_state.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/widgets/offline_download_limit_sheet.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/player_theme.dart';

class OfflineDownloadButton extends StatelessWidget {
  const OfflineDownloadButton({
    super.key,
    required this.episode,
    this.chip = false,
    this.column = false,
  });

  final EpisodeModel episode;
  final bool chip;
  final bool column;

  Future<void> _handleTap(
    BuildContext context,
    OfflineLibraryState state,
  ) async {
    final cubit = context.read<OfflineLibraryCubit>();
    if (!cubit.canDownload(episode)) {
      Toasts.displayToast(AppTexts.cannotDownloadEpisode);
      return;
    }
    if (state.isDownloading(episode.uuid)) {
      await cubit.cancel(episode.uuid);
      return;
    }
    if (state.isDownloaded(episode.uuid)) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            AppTexts.deleteDownload,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Text(AppTexts.deleteDownloadConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                AppTexts.cancel,
                style: const TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                AppTexts.delete,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
      if (confirmed == true && context.mounted) {
        await cubit.remove(episode.uuid);
        Toasts.displayToast(AppTexts.downloadRemoved);
      }
      return;
    }
    if (!context.read<PremiumCubit>().state.isPremium &&
        cubit.atFreeLimit(isPremium: false)) {
      if (context.mounted) {
        await showOfflineDownloadLimitSheet(
          context,
          used: state.slotCount,
        );
      }
      return;
    }
    Toasts.displayToast(AppTexts.downloadStarted);
    final ok = await cubit.download(
      episode,
      isPremium: context.read<PremiumCubit>().state.isPremium,
    );
    if (ok) {
      Toasts.displayToast(AppTexts.downloadComplete);
    } else if (!cubit.state.isDownloading(episode.uuid) &&
        cubit.state.failed.contains(episode.uuid)) {
      Toasts.displayToast(AppTexts.downloadFailedGeneric);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!context.read<OfflineLibraryCubit>().canDownload(episode)) {
      return const SizedBox.shrink();
    }
    return BlocBuilder<PremiumCubit, PremiumState>(
      buildWhen: (prev, next) => prev.isPremium != next.isPremium,
      builder: (context, _) {
        return BlocBuilder<OfflineLibraryCubit, OfflineLibraryState>(
          buildWhen: (prev, next) {
            final uuid = episode.uuid;
            return prev.isDownloaded(uuid) != next.isDownloaded(uuid) ||
                prev.isDownloading(uuid) != next.isDownloading(uuid) ||
                prev.progress[uuid] != next.progress[uuid] ||
                prev.slotCount != next.slotCount;
          },
          builder: (context, state) {
            final uuid = episode.uuid;
            final downloading = state.isDownloading(uuid);
            final downloaded = state.isDownloaded(uuid);
            final progress = state.progress[uuid] ?? 0;
            final locked = context.read<OfflineLibraryCubit>().atFreeLimit(
                  isPremium: context.read<PremiumCubit>().state.isPremium,
                ) &&
                !downloaded &&
                !downloading;

            if (column) {
              return _ColumnButton(
                downloading: downloading,
                downloaded: downloaded,
                progress: progress,
                locked: locked,
                onTap: () => _handleTap(context, state),
              );
            }

            if (chip) {
              return _Chip(
                downloading: downloading,
                downloaded: downloaded,
                progress: progress,
                locked: locked,
                onTap: () => _handleTap(context, state),
              );
            }

            return Material(
              color: HomePageTheme.canvas,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => _handleTap(context, state),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: _StatusIcon(
                    downloading: downloading,
                    downloaded: downloaded,
                    progress: progress,
                    locked: locked,
                    size: 20,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _ColumnButton extends StatelessWidget {
  const _ColumnButton({
    required this.downloading,
    required this.downloaded,
    required this.progress,
    required this.locked,
    required this.onTap,
  });

  final bool downloading;
  final bool downloaded;
  final double progress;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = downloaded
        ? AppTexts.savedOffline
        : downloading
            ? AppTexts.downloadingPercent((progress * 100).round())
            : AppTexts.download;

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          width: 72,
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: PlayerTheme.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: PlayerTheme.hairline),
                ),
                child: Center(
                  child: _StatusIcon(
                    downloading: downloading,
                    downloaded: downloaded,
                    progress: progress,
                    locked: locked,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: PlayerTheme.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.downloading,
    required this.downloaded,
    required this.progress,
    required this.locked,
    required this.onTap,
  });

  final bool downloading;
  final bool downloaded;
  final double progress;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = downloaded
        ? AppTexts.savedOffline
        : downloading
        ? AppTexts.downloadingPercent((progress * 100).round())
        : AppTexts.download;

    return Material(
      color: PlayerTheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: PlayerTheme.hairline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StatusIcon(
                downloading: downloading,
                downloaded: downloaded,
                progress: progress,
                locked: locked,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: PlayerTheme.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({
    required this.downloading,
    required this.downloaded,
    required this.progress,
    required this.locked,
    required this.size,
  });

  final bool downloading;
  final bool downloaded;
  final double progress;
  final bool locked;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (downloading) {
      return SizedBox(
        width: size,
        height: size,
        child: CircularProgressIndicator(
          value: progress > 0.02 ? progress : null,
          strokeWidth: 2.2,
          color: AppColors.primary2,
        ),
      );
    }
    if (downloaded) {
      return Icon(
        Icons.download_done_rounded,
        size: size,
        color: AppColors.primary2,
      );
    }
    if (locked) {
      return Icon(Icons.lock_rounded, size: size, color: AppColors.amberTwo);
    }
    return Icon(Icons.download_rounded, size: size, color: AppColors.primary2);
  }
}
