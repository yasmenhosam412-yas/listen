import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/monetization/monetization_config.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/widgets/nav_shape.dart';
import 'package:liste/screens/listener_flow/offline_library/data/downloaded_episode.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/offline_library_cubit.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/offline_library_state.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/widgets/offline_episode_tile.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/widgets/offline_library_empty.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/widgets/offline_library_header.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/widgets/fav_search_bar.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class OfflineLibraryScreen extends StatefulWidget {
  const OfflineLibraryScreen({super.key, required this.onSelectNew});

  final Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  )
  onSelectNew;

  @override
  State<OfflineLibraryScreen> createState() => _OfflineLibraryScreenState();
}

class _OfflineLibraryScreenState extends State<OfflineLibraryScreen> {
  String _query = '';

  List<DownloadedEpisode> _filtered(List<DownloadedEpisode> items) {
    final q = _query.toLowerCase().trim();
    if (q.isEmpty) return items;
    return items.where((item) {
      return item.title.toLowerCase().contains(q) ||
          item.description.toLowerCase().contains(q);
    }).toList();
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(0)} KB';
    final mb = kb / 1024;
    if (mb < 1024) return '${mb.toStringAsFixed(1)} MB';
    return '${(mb / 1024).toStringAsFixed(1)} GB';
  }

  Future<void> _confirmDelete(DownloadedEpisode item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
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
    if (confirmed == true && mounted) {
      await context.read<OfflineLibraryCubit>().remove(item.uuid);
    }
  }

  void _play(List<DownloadedEpisode> visible, DownloadedEpisode item) {
    final episodes = visible.map((e) => e.toEpisode()).toList();
    final selected = item.toEpisode();
    widget.onSelectNew(selected, Duration.zero, episodes);
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        body: SafeArea(
          bottom: false,
          child: BlocBuilder<OfflineLibraryCubit, OfflineLibraryState>(
            builder: (context, state) {
              final premium = context.watch<PremiumCubit>().state.isPremium;
              final visible = _filtered(state.items);
              return Column(
                children: [
                  OfflineLibraryHeader(
                    itemCount: state.count,
                    storageLabel: _formatBytes(state.totalBytes),
                    quotaLabel: premium
                        ? null
                        : AppTexts.offlineFreeQuota(
                            state.slotCount.clamp(
                              0,
                              MonetizationConfig.freeOfflineDownloadLimit,
                            ),
                            MonetizationConfig.freeOfflineDownloadLimit,
                          ),
                    onUpgrade: premium
                        ? null
                        : () => PremiumAccess.openPaywall(context),
                  ),
                  if (state.items.isNotEmpty)
                    FavSearchBar(
                      query: _query,
                      onChanged: (value) => setState(() => _query = value),
                      onClear: () => setState(() => _query = ''),
                    ),
                  Expanded(
                    child: visible.isEmpty
                        ? OfflineLibraryEmpty(
                            filtered:
                                _query.isNotEmpty && state.items.isNotEmpty,
                          )
                        : ListView.builder(
                            padding: EdgeInsets.fromLTRB(
                              16,
                              16,
                              16,
                              ListenerBottomNavBar.clearance(
                                    MediaQuery.paddingOf(context).bottom,
                                  ) +
                                  24,
                            ),
                            itemCount: visible.length,
                            itemBuilder: (context, index) {
                              final item = visible[index];
                              return OfflineEpisodeTile(
                                item: item,
                                sizeLabel: _formatBytes(item.bytes),
                                onPlay: () => _play(visible, item),
                                onDelete: () => _confirmDelete(item),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
