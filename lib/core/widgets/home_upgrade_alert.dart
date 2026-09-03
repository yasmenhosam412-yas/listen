import 'package:flutter/material.dart';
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
    return UpgradeAlert(
      upgrader: AppUpgrader.instance,
      child: content,
    );
  }
}
