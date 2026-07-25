import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/talker_flow/core/talker_nav.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/manager/home_talker_bloc.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/pages/home_tab_screen.dart';
import 'package:liste/screens/talker_flow/inspiration_tab/presentation/pages/inspiration_tab.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/pages/podcast_tab.dart';
import 'package:liste/screens/talker_flow/static_tab/presentation/screens/static_tab.dart';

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
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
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
      child: Theme(
        data: HomePageTheme.pageTheme(context),
        child: Scaffold(
          backgroundColor: HomePageTheme.canvas,
          body: Stack(
            children: [
              Positioned(
                top: -90,
                right: -50,
                child: IgnorePointer(
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFF3E9BE8).withValues(
                            alpha: HomePageTheme.isDark ? 0.18 : 0.12,
                          ),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              IndexedStack(index: currentIndex, children: screens),
              TalkerBottomNavBar(
                currentIndex: currentIndex,
                bottomPadding: bottomPadding,
                onChanged: (value) {
                  setState(() {
                    currentIndex = value;
                    if (value != 0) {
                      _uploadedAudioUrl = null;
                      _uploadedTopic = null;
                    }
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
