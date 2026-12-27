import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_constants.dart';
import '../../shared/widgets/depth_backdrop.dart';
import 'round_glass.dart';

abstract final class GameColors {
  static const black = Color(0xFF0D0D0D);
  static const panel = Color(0xFF212120);
  static const tint = Color(0xFF39301A);
  static const edge = Color(0xFF403C30);
  static const yellow = Color(0xFFFFD531);
  static const muted =
      previewAppStyle ? AppColors.textSecondary : Color(0xFFBDBAB2);
  static const text = previewAppStyle ? AppColors.textPrimary : Colors.white;
  static const accent = previewAppStyle ? AppColors.darkGold : yellow;
  static const error = previewAppStyle ? AppColors.error : Color(0xFFFF928D);
}

/// Keep the game palette local to setup, rounds and their help sheets.
class GameTheme extends StatelessWidget {
  const GameTheme({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (previewAppStyle) {
      final theme = Theme.of(context);
      return Theme(
          data: theme.copyWith(
            scaffoldBackgroundColor: Colors.transparent,
            colorScheme: theme.colorScheme
                .copyWith(primary: AppColors.darkGold, onPrimary: Colors.white),
            appBarTheme: theme.appBarTheme.copyWith(
                backgroundColor: Colors.transparent,
                foregroundColor: AppColors.textPrimary,
                systemOverlayStyle: SystemUiOverlayStyle.dark),
          ),
          child: Stack(
              fit: StackFit.expand, children: [const DepthBackdrop(), child]));
    }
    final type = Theme.of(context)
        .textTheme
        .apply(bodyColor: Colors.white, displayColor: Colors.white);
    return Theme(
      data: ThemeData(
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
            primary: GameColors.yellow,
            onPrimary: GameColors.black,
            surface: GameColors.panel,
            onSurface: Colors.white,
            secondary: GameColors.yellow,
            onSecondary: GameColors.black,
            error: GameColors.error),
        textTheme: type,
        scaffoldBackgroundColor: Colors.transparent,
        appBarTheme: const AppBarTheme(
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            surfaceTintColor: Colors.transparent,
            foregroundColor: Colors.white,
            systemOverlayStyle: SystemUiOverlayStyle.light),
        textSelectionTheme: const TextSelectionThemeData(
            selectionColor: Color(0x66FFD531),
            selectionHandleColor: GameColors.yellow),
      ),
      child: Stack(fit: StackFit.expand, children: [
        const RepaintBoundary(child: CustomPaint(painter: RoundBackdrop())),
        child,
      ]),
    );
  }
}

class GameIconButton extends StatelessWidget {
  const GameIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color = GameColors.text,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) => RoundGlass(
        child: IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon, size: 21, color: color),
        ),
      );
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color = GameColors.accent});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
        text,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w800, letterSpacing: 1.7, color: color),
      );
}

class GameFooter extends StatelessWidget {
  const GameFooter({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 16),
        child: child,
      );
}

class GameButton extends StatelessWidget {
  const GameButton(this.label, {super.key, required this.onPressed, this.icon});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final color = enabled ? GameColors.black : GameColors.muted;
    return RoundGlass(
      adaptSurface: false,
      radius: 20,
      tint: enabled
          ? const Color(0xC0FFC818)
          : (previewAppStyle
              ? const Color(0xFFE4E7F0)
              : const Color(0x9916110A)),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: enabled
              ? const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xEDFFF09F),
                      Color(0xD9FFD531),
                      Color(0xCCFFB915)
                    ],
                  ),
                )
              : null,
          child: Semantics(
            button: true,
            enabled: enabled,
            child: InkWell(
              onTap: onPressed,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 22, color: color),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        label.toUpperCase(),
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: color,
                                letterSpacing: .6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void showGameSheet(BuildContext context, {required WidgetBuilder builder}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    elevation: 0,
    backgroundColor: Colors.transparent,
    builder: (context) => Padding(
      padding: const EdgeInsets.all(8),
      child: RoundGlass(
        radius: 28,
        blur: 24,
        tint: const Color(0xDE141414),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: previewAppStyle ? Colors.black26 : Colors.white38,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                builder(context),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void showRules(BuildContext context) {
  const steps = [
    (
      'Check your card',
      'Swipe up to peek. Release to hide your card. Tap Next player to pass the phone. The last player taps Start round.'
    ),
    (
      'Keep your role secret',
      'Players see the same word. Impostors see only their role and, if hints are on, one vague clue.'
    ),
    (
      'Go clockwise',
      'The highlighted player starts. Say one word each without giving away the secret. Impostors try to blend in.'
    ),
    (
      'Who was it?',
      'Discuss and vote out loud. Hold “Who was it?” to reveal the impostors and the secret word.'
    ),
  ];
  showGameSheet(
    context,
    builder: (context) =>
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('How to play', style: Theme.of(context).textTheme.headlineMedium),
      for (final (i, step) in steps.indexed)
        Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                    radius: 15,
                    backgroundColor: GameColors.yellow,
                    foregroundColor: GameColors.black,
                    child: Text('${i + 1}')),
                const SizedBox(width: 14),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(step.$1,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 3),
                      Text(step.$2),
                    ])),
              ],
            )),
      const SizedBox(height: 24),
      GameButton('Got it', onPressed: () => Navigator.pop(context)),
    ]),
  );
}
