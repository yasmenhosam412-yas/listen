import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/manager/home_talker_bloc.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/pages/home_tab_screen.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/pages/podcast_tab.dart';
import 'package:liste/screens/talker_flow/static_tab/presentation/screens/static_tab.dart';
import '../../core/services/service_locator.dart';
import '../../core/utils/bloc_enum.dart';

class TalkerHome extends StatefulWidget {
  final List<String> cats;

  const TalkerHome({super.key, required this.cats});

  @override
  State<TalkerHome> createState() => _TalkerHomeState();
}

class _TalkerHomeState extends State<TalkerHome> {
  late final List<Widget> screens;

  @override
  void initState() {
    super.initState();
    screens = [const PublishTabScreen(), const PodcastTab(), StaticsTab()];
  }

  int currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => HomeTalkerBloc(sl(), sl(), sl(), sl()),
        ),
        BlocProvider(
          create: (context) =>
              PodcastBloc(sl(), sl(),sl())..add(GetPublishEpisodeTalkerEvent()),
        ),
      ],
      child: BlocListener<HomeTalkerBloc, HomeTalkerState>(
        listener: (context, state) {
          if (state.requestState == RequestState.loaded) {
            context.read<PodcastBloc>().add(GetPublishEpisodeTalkerEvent());
          }
        },
        child: Scaffold(
          body: IndexedStack(index: currentIndex, children: screens),
          bottomNavigationBar: BottomNavigationBar(
            selectedItemColor: Colors.white,
            unselectedItemColor: Colors.grey.shade400,
            backgroundColor: AppColors.primary2,
            currentIndex: currentIndex,
            onTap: (value) => setState(() => currentIndex = value),
            items: [
              BottomNavigationBarItem(
                icon: const Icon(Icons.publish),
                label: AppTexts.publish,
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.podcasts),
                label: AppTexts.podcastsE,
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.stacked_bar_chart_outlined),
                label: AppTexts.statics,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
