import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import 'depth_backdrop.dart';

/// Share the onboarding light and depth in opt-in debug builds.
class AppPage extends StatelessWidget {
  const AppPage({super.key, this.appBar, required this.body});
  final PreferredSizeWidget? appBar;
  final Widget body;

  static const card = BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.all(Radius.circular(22)),
    boxShadow: shadows,
  );
  static const shadows = [
    BoxShadow(color: Color(0x14525890), blurRadius: 22, offset: Offset(0, 9)),
    BoxShadow(color: Color(0x07525890), blurRadius: 4, offset: Offset(0, 2)),
  ];

  @override
  Widget build(BuildContext context) {
    final page = Scaffold(
      backgroundColor:
          previewAppStyle ? Colors.transparent : AppColors.richBlack,
      appBar: appBar,
      body: body,
    );
    if (!previewAppStyle) return page;
    return Stack(fit: StackFit.expand, children: [const DepthBackdrop(), page]);
  }
}
