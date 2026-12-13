import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/activity_provider.dart';

/// Sits above the whole app and tells [activityProvider] when the app is in
/// the foreground, so the "TODAY" timer only counts time actually spent in
/// the app. Also keeps the provider alive for the lifetime of the app.
class ActivityTracker extends ConsumerStatefulWidget {
  const ActivityTracker({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ActivityTracker> createState() => _ActivityTrackerState();
}

class _ActivityTrackerState extends ConsumerState<ActivityTracker>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final foreground =
        lifecycle == null || lifecycle == AppLifecycleState.resumed;
    // Creates the controller (starts the timer) on first read.
    ref.read(activityProvider.notifier).setForeground(foreground);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    ref
        .read(activityProvider.notifier)
        .setForeground(state == AppLifecycleState.resumed);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
