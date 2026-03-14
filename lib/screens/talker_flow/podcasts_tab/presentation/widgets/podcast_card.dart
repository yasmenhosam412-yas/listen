import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_state.dart';

import '../../../../../core/utils/app_text_styles.dart';
import '../../../../../core/utils/paddings.dart';
import '../manager/podcast_event.dart';

class PodcastCard extends StatelessWidget {
  final PodcastEpisodePublishModel item;

  const PodcastCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        side: BorderSide(color: Colors.black, width: 1),
        borderRadius: BorderRadiusGeometry.circular(10),
      ),
      color: Colors.white,
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.only(
              topRight: Radius.circular(10),
              topLeft: Radius.circular(10),
            ),
            child: CachedNetworkImage(
              width: double.infinity,
              height: MediaQuery.sizeOf(context).height * 0.18,
              imageUrl: item.imageUrl,
              fit: BoxFit.cover,
            ),
          ),
          SizedBox(height: AppPadding.small),
          Text(
            item.title,
            style: AppTextStyles.font14Black,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppPadding.small),
          Text(
            item.desc,
            style: AppTextStyles.font14Black.copyWith(
              color: Colors.blueGrey,
              fontSize: 12,
              overflow: TextOverflow.ellipsis,
            ),
            maxLines: 2,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
