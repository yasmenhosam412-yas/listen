import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/manager/home_talker_bloc.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/pages/home_tab_screen.dart';
import 'package:liste/screens/talker_flow/inspiration_tab/presentation/pages/inspiration_tab.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/pages/podcast_tab.dart';
import 'package:liste/screens/talker_flow/static_tab/presentation/screens/static_tab.dart';
import '../../core/services/service_locator.dart';

class TalkerHome extends StatefulWidget {
  const TalkerHome({super.key});

  @override
  State<TalkerHome> createState() => _TalkerHomeState();
}

class _TalkerHomeState extends State<TalkerHome> {
  int currentIndex = 0;
  String? _uploadedAudioUrl;
  String? _uploadedTopic;

  @override
  void initState() {
    super.initState();
    _subscribeToTalkerTopic();
  }

  void _subscribeToTalkerTopic() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      NotificationService().subscribeToTalker(user.uid);
      NotificationService().subscribeToPodcast(user.uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final List<Widget> screens = [
      PublishTabScreen(
        key: ValueKey(
          '${_uploadedAudioUrl ?? 'none'}_${_uploadedTopic ?? 'none'}',
        ),
        initialAudioUrl: _uploadedAudioUrl,
        initialTitle: _uploadedTopic,
      ),
      InspirationTab(
        onUploadSuccess: (url, topic) {
          setState(() {
            _uploadedAudioUrl = url;
            _uploadedTopic = topic;
            currentIndex = 0;
          });
        },
      ),
      const PodcastTab(),
      const StaticsTab(),
    ];

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => HomeTalkerBloc(sl(), sl(), sl(), sl(), sl()),
        ),
        BlocProvider(
          create: (context) =>
              PodcastBloc(sl(), sl(), sl())
                ..add(GetPublishEpisodeTalkerEvent()),
        ),
      ],
      child: Scaffold(
        body: IndexedStack(index: currentIndex, children: screens),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.1),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: BottomNavigationBar(
            elevation: 0,
            type: BottomNavigationBarType.fixed,
            selectedItemColor: AppColors.primary2,
            unselectedItemColor: Colors.grey.shade500,
            backgroundColor:
                theme.bottomNavigationBarTheme.backgroundColor ??
                theme.colorScheme.surface,
            currentIndex: currentIndex,
            selectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.normal,
              fontSize: 12,
            ),
            onTap: (value) {
              setState(() {
                currentIndex = value;
                if (value != 0) {
                  _uploadedAudioUrl = null;
                  _uploadedTopic = null;
                }
              });
            },
            items: [
              BottomNavigationBarItem(
                icon: const Icon(Icons.add_circle_outline),
                activeIcon: const Icon(Icons.add_circle),
                label: AppTexts.publish,
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.lightbulb_outline_rounded),
                activeIcon: const Icon(Icons.lightbulb_rounded),
                label: AppTexts.inspiration,
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.podcasts_outlined),
                activeIcon: const Icon(Icons.podcasts),
                label: AppTexts.podcastsE,
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.bar_chart_outlined),
                activeIcon: const Icon(Icons.bar_chart),
                label: AppTexts.statics,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
