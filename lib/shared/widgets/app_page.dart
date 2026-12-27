import 'package:flutter/material.dart';

import 'depth_backdrop.dart';

/// Keep the shared backdrop visible behind transparent screens.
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
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          const DepthBackdrop(),
          Scaffold(
              backgroundColor: Colors.transparent, appBar: appBar, body: body),
        ],
      );
}
