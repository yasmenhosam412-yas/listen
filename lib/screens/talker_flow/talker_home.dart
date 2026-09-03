import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/talker_flow/core/talker_chrome.dart';
import 'package:liste/screens/talker_flow/core/talker_nav.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/manager/home_talker_bloc.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/pages/home_tab_screen.dart';
import 'package:liste/screens/talker_flow/inspiration_tab/presentation/pages/inspiration_tab.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/pages/podcast_tab.dart';
import 'package:liste/screens/talker_flow/static_tab/presentation/screens/static_tab.dart';
import 'package:liste/screens/talker_flow/writer_tab/presentation/writer_studio_tab.dart';

class TalkerHome extends StatefulWidget {
  const TalkerHome({super.key, this.startAsWriter = false});

  final bool startAsWriter;

  @override
  State<TalkerHome> createState() => _TalkerHomeState();
}

class _TalkerHomeState extends State<TalkerHome> {
  int currentIndex = 0;
  late bool _writerMode = widget.startAsWriter;
  String? _uploadedAudioUrl;
  String? _uploadedTopic;
  String? _uploadedDescription;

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

  void _setWriterMode(bool writer) {
    if (_writerMode == writer) return;
    setState(() {
      _writerMode = writer;
      currentIndex = 0;
      _uploadedAudioUrl = null;
      _uploadedTopic = null;
      _uploadedDescription = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final List<Widget> screens = _writerMode
        ? const [
            WriterStudioTab(),
            StaticsTab(writerMode: true),
          ]
        : [
            PublishTabScreen(
              key: ValueKey(
                '${_uploadedAudioUrl ?? 'none'}_${_uploadedTopic ?? 'none'}_${_uploadedDescription ?? 'none'}',
              ),
              initialAudioUrl: _uploadedAudioUrl,
              initialTitle: _uploadedTopic,
              initialDescription: _uploadedDescription,
            ),
            InspirationTab(
              onUploadSuccess: (url, topic, {description}) {
                setState(() {
                  _uploadedAudioUrl = url;
                  _uploadedTopic = topic;
                  _uploadedDescription = description;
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
          create: (context) =>
              HomeTalkerBloc(sl(), sl(), sl(), sl(), sl())
                ..add(GetPodcastEvent()),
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
                          const Color(0xFFC45C26).withValues(
                            alpha: HomePageTheme.isDark ? 0.16 : 0.12,
                          ),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Column(
                children: [
                  SafeArea(
                    bottom: false,
                    child: CreatorModeBar(
                      writerMode: _writerMode,
                      onChanged: _setWriterMode,
                    ),
                  ),
                  Expanded(
                    child: IndexedStack(index: currentIndex, children: screens),
                  ),
                ],
              ),
              TalkerBottomNavBar(
                currentIndex: currentIndex,
                bottomPadding: bottomPadding,
                writerMode: _writerMode,
                onChanged: (value) {
                  setState(() {
                    currentIndex = value;
                    if (value != 0) {
                      _uploadedAudioUrl = null;
                      _uploadedTopic = null;
                      _uploadedDescription = null;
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
