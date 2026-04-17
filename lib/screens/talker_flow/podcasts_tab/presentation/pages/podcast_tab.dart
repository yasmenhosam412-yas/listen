import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_state.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/widgets/podcast_card.dart';
import '../../../../../core/routes/routes.dart';
import '../../../../../core/utils/bloc_enum.dart';
import '../../../../../core/utils/toasts.dart';
import '../manager/podcast_bloc.dart';

class PodcastTab extends StatefulWidget {
  const PodcastTab({super.key});

  @override
  State<PodcastTab> createState() => _PodcastTabState();
}

class _PodcastTabState extends State<PodcastTab> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          context.read<PodcastBloc>().add(GetPublishEpisodeTalkerEvent());
        },
        backgroundColor: Colors.white,
        color: AppColors.primary2,
        child: BlocBuilder<PodcastBloc, PodcastTalkerState>(
          builder: (context, state) {
            if (state.published.isEmpty) {
              return _buildEmptyState();
            }

            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 20,
                      crossAxisSpacing: 20,
                      childAspectRatio: 0.72,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final item = state.published[index];
                        return _buildWrappedCard(item);
                      },
                      childCount: state.published.length,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildWrappedCard(dynamic item) {
    return GestureDetector(
      onLongPress: () => _showDeleteDialog(item),
      onTap: () {
        context.push(Routes.podcastDetails, extra: item);
      },
      child: PodcastCard(item: item),
    );
  }

  void _showDeleteDialog(dynamic item) {
    final bloc = context.read<PodcastBloc>();
    showDialog(
      context: context,
      builder: (dialogContext) {
        return BlocConsumer<PodcastBloc, PodcastTalkerState>(
          bloc: bloc,
          listener: (context, state) {
            if (state.requestStateDelete == RequestState.loaded) {
              Navigator.pop(dialogContext);
            }
            if (state.requestStateDelete == RequestState.error) {
              Toasts.displayToast(state.errorMessage);
            }
          },
          builder: (context, state) {
            final isLoading = state.requestStateDelete == RequestState.loading;

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              backgroundColor: Colors.white,
              title: Text(
                AppTexts.deleteE,
                style: AppTextStyles.font16Black.copyWith(fontWeight: FontWeight.w900),
              ),
              content: Text(
                AppTexts.sureE,
                style: AppTextStyles.font14Grey,
              ),
              actions: [
                TextButton(
                  onPressed: isLoading ? null : () => Navigator.pop(dialogContext),
                  child: Text(
                    AppTexts.cancel,
                    style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.bold),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent.withValues(alpha: 0.1),
                    elevation: 0,
                    foregroundColor: Colors.redAccent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: isLoading
                      ? null
                      : () {
                          bloc.add(DeletePublishEpisodeTalkerEvent(item.uuid));
                        },
                  child: isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.redAccent),
                        )
                      : Text(
                          AppTexts.deletee,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 20,
                )
              ],
            ),
            child: Icon(
              Icons.mic_none_rounded,
              size: 64,
              color: Colors.grey.shade300,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            AppTexts.noYet,
            style: AppTextStyles.font16Black.copyWith(
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Your published podcasts will appear here",
            style: AppTextStyles.font14Grey,
          ),
        ],
      ),
    );
  }
}
