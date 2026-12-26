import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

abstract final class GameColors {
  static const black = Color(0xFF0D0D0D);
  static const panel = Color(0xFF212120);
  static const tint = Color(0xFF39301A);
  static const edge = Color(0xFF403C30);
  static const yellow = Color(0xFFFFD531);
  static const muted = Color(0xFFBDBAB2);
  static const error = Color(0xFFFF928D);
}

/// Keep the game palette local to setup, rounds and their help sheets.
class GameTheme extends StatelessWidget {
  const GameTheme({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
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
        scaffoldBackgroundColor: GameColors.black,
        appBarTheme: const AppBarTheme(
            backgroundColor: GameColors.black,
            surfaceTintColor: Colors.transparent,
            foregroundColor: Colors.white,
            systemOverlayStyle: SystemUiOverlayStyle.light),
        textSelectionTheme: const TextSelectionThemeData(
            selectionColor: Color(0x66FFD531),
            selectionHandleColor: GameColors.yellow),
      ),
      child: child,
    );
  }
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color = GameColors.yellow});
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
    return Semantics(
        button: true,
        enabled: enabled,
        child: Material(
          color: enabled ? const Color(0xFFC69910) : GameColors.edge,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Ink(
              decoration: ShapeDecoration(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                color: enabled ? null : GameColors.panel,
                gradient: enabled
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFFFE05B), GameColors.yellow])
                    : null,
              ),
              child: InkWell(
                customBorder: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                onTap: onPressed,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, size: 22, color: color),
                          const SizedBox(width: 8)
                        ],
                        Flexible(
                            child: Text(label.toUpperCase(),
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: color,
                                        letterSpacing: .6))),
                      ]),
                ),
              ),
            ),
          ),
        ));
  }
}

void showRules(BuildContext context) {
  const steps = [
    (
      'Check your card',
      'Swipe up on your card to see it privately. Lift your finger to hide it before passing the phone.'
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
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: GameColors.panel,
    builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('How to play',
                style: Theme.of(context).textTheme.headlineMedium),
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
        )),
  );
}
