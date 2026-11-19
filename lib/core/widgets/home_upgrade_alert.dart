import 'package:flutter/material.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:upgrader/upgrader.dart';

class AppUpgrader {
  AppUpgrader._();

  static final Upgrader instance = Upgrader(
    durationUntilAlertAgain: const Duration(hours: 24),
    debugLogging: false,
  );

  static Future<bool> ensureInitialized() => instance.initialize();
}

/// Shows the store update dialog only after splash, on listener/talker home.
class HomeUpgradeAlert extends StatefulWidget {
  const HomeUpgradeAlert({super.key, required this.child});

  final Widget child;

  @override
  State<HomeUpgradeAlert> createState() => _HomeUpgradeAlertState();
}

class _HomeUpgradeAlertState extends State<HomeUpgradeAlert> {
  final GlobalKey _contentKey = GlobalKey();
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    AppUpgrader.ensureInitialized();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 450), () {
        if (mounted) setState(() => _ready = true);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final content = KeyedSubtree(
      key: _contentKey,
      child: widget.child,
    );
    if (!_ready) return content;
    return _StyledUpgradeAlert(
      upgrader: AppUpgrader.instance,
      child: content,
    );
  }
}

class _StyledUpgradeAlert extends UpgradeAlert {
  _StyledUpgradeAlert({super.upgrader, super.child});

  @override
  UpgradeAlertState createState() => _StyledUpgradeAlertState();
}

class _StyledUpgradeAlertState extends UpgradeAlertState {
  @override
  Widget alertDialog(
    Key? key,
    String title,
    String message,
    String? releaseNotes,
    BuildContext context,
    bool cupertino,
    UpgraderMessages messages,
  ) {
    HomePageTheme.isDark = Theme.of(context).brightness == Brightness.dark;
    final isBlocked = widget.upgrader.blocked();
    final showIgnore = isBlocked ? false : widget.showIgnore;
    final showLater = isBlocked ? false : widget.showLater;
    final prompt = widget.showPrompt
        ? messages.message(UpgraderMessage.prompt)
        : null;
    final notesLabel = messages.message(UpgraderMessage.releaseNotes);
    final updateLabel =
        messages.message(UpgraderMessage.buttonTitleUpdate) ?? '';
    final laterLabel = messages.message(UpgraderMessage.buttonTitleLater);
    final ignoreLabel = messages.message(UpgraderMessage.buttonTitleIgnore);

    return Dialog(
      key: key,
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: HomePageTheme.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: HomePageTheme.hairline),
          boxShadow: HomePageTheme.heroShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [HomePageTheme.accent, HomePageTheme.accentDeep],
                  ),
                ),
                child: const Icon(
                  Icons.system_update_rounded,
                  color: Colors.white,
                  size: 34,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                key: const Key('upgrader.dialog.title'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: HomePageTheme.inkPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: HomePageTheme.inkMuted,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          height: 1.45,
                        ),
                      ),
                      if (prompt != null && prompt.trim().isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          prompt,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: HomePageTheme.inkPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            height: 1.4,
                          ),
                        ),
                      ],
                      if (releaseNotes != null &&
                          releaseNotes.trim().isNotEmpty) ...[
                        const SizedBox(height: 14),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: HomePageTheme.surfaceMuted,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (notesLabel != null &&
                                    notesLabel.trim().isNotEmpty)
                                  Text(
                                    notesLabel,
                                    style: TextStyle(
                                      color: HomePageTheme.inkPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                if (notesLabel != null &&
                                    notesLabel.trim().isNotEmpty)
                                  const SizedBox(height: 6),
                                Text(
                                  releaseNotes,
                                  style: TextStyle(
                                    color: HomePageTheme.inkMuted,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [HomePageTheme.accent, HomePageTheme.accentDeep],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => onUserUpdated(context, !isBlocked),
                      child: Center(
                        child: Text(
                          updateLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (showLater || showIgnore)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      if (showLater)
                        Expanded(
                          child: TextButton(
                            onPressed: () => onUserLater(context, true),
                            child: Text(
                              laterLabel ?? '',
                              style: TextStyle(
                                color: HomePageTheme.inkMuted,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      if (showIgnore)
                        Expanded(
                          child: TextButton(
                            onPressed: () => onUserIgnored(context, true),
                            child: Text(
                              ignoreLabel ?? '',
                              style: TextStyle(
                                color: HomePageTheme.inkMuted,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
