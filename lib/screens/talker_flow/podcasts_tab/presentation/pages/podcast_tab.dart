import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_state.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/widgets/podcast_card.dart';
import '../manager/podcast_bloc.dart';

class PodcastTab extends StatefulWidget {
  const PodcastTab({super.key});

  @override
  State<PodcastTab> createState() => _PodcastTabState();
}

class _PodcastTabState extends State<PodcastTab> {
  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        context.read<PodcastBloc>().add(GetPublishEpisodeTalkerEvent());
      },
      backgroundColor: Colors.white,
      color: AppColors.primary2,
      child: Scaffold(
        body: BlocBuilder<PodcastBloc, PodcastTalkerState>(
          builder: (context, state) {
            return (state.published.isNotEmpty)
                ? Padding(
                    padding: const EdgeInsets.all(AppPadding.small),
                    child: GridView.builder(
                      itemCount: state.published.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: AppPadding.small,
                        crossAxisSpacing: AppPadding.small,
                        childAspectRatio: 0.8,
                      ),
                      itemBuilder: (context, index) {
                        final item = state.published[index];
                        return PodcastCard(item: item);
                      },
                    ),
                  )
                : Center(
                    child: Text(
                      AppTexts.noYet,
                      style: AppTextStyles.font16Black,
                    ),
                  );
          },
        ),
      ),
    );
  }
}
