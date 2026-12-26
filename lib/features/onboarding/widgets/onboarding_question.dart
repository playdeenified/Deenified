import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'onboarding_ui.dart';

class OnboardingQuestion extends StatelessWidget {
  const OnboardingQuestion(
      {super.key,
      required this.title,
      required this.label,
      required this.choices,
      required this.onContinue,
      this.detail,
      this.grid = false});
  final String title;
  final String label;
  final String? detail;
  final List<Widget> choices;
  final VoidCallback? onContinue;
  final bool grid;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 680;
    final columns =
        grid && MediaQuery.textScalerOf(context).scale(16) < 23 ? 2 : 1;
    return OnboardingPage(
      alignment: const Alignment(0, -.64),
      footer: OnboardingButton('Continue', onPressed: onContinue),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        OnboardingTitle(title, label: label, detail: detail),
        SizedBox(height: compact ? 14 : 26),
        for (var i = 0; i < choices.length; i += columns) ...[
          if (i > 0) SizedBox(height: compact ? 8 : 12),
          if (columns == 2 && i + 1 < choices.length)
            IntrinsicHeight(
                child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: choices[i]),
                const SizedBox(width: 12),
                Expanded(child: choices[i + 1])
              ],
            ))
          else
            choices[i],
        ],
      ]),
    );
  }
}

class OnboardingChoice extends StatelessWidget {
  const OnboardingChoice(
      {super.key,
      required this.label,
      required this.badge,
      required this.selected,
      required this.onTap,
      this.detail,
      this.tile = false,
      this.multiple = false});
  final String label;
  final String? detail;
  final Widget badge;
  final bool selected;
  final bool tile;
  final bool multiple;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 680;
    final name = Text(label,
        textAlign: tile ? TextAlign.center : TextAlign.left,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: OnboardingPalette.ink,
            fontSize: compact ? 14.5 : 16,
            fontWeight: FontWeight.w700,
            height: 1.2));
    final mark = AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 22,
        width: 22,
        decoration: BoxDecoration(
          color: selected ? OnboardingPalette.honey : Colors.white,
          borderRadius: BorderRadius.circular(multiple ? 7 : 12),
          border: Border.all(
              color:
                  selected ? OnboardingPalette.honey : const Color(0xFFDCE1ED),
              width: 1.5),
        ),
        child: selected
            ? const Icon(Icons.check_rounded,
                size: 17, color: OnboardingPalette.ink)
            : null);
    return Semantics(
      selected: selected,
      button: true,
      child: OnboardingCard(
        selected: selected,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        padding: tile
            ? EdgeInsets.all(compact ? 7 : 10)
            : EdgeInsets.symmetric(
                horizontal: compact ? 9 : 14, vertical: compact ? 6 : 13),
        child: tile
            ? Stack(alignment: Alignment.center, children: [
                Padding(
                    padding: EdgeInsets.symmetric(
                        vertical: compact ? 4 : 10, horizontal: 2),
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          badge,
                          SizedBox(height: compact ? 6 : 14),
                          ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 39),
                              child: Center(child: name)),
                        ])),
                if (selected || multiple)
                  Positioned(top: 0, right: 0, child: mark),
              ])
            : Row(children: [
                badge,
                SizedBox(width: compact ? 8 : 13),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      name,
                      if (detail != null) ...[
                        const SizedBox(height: 3),
                        Text(detail!,
                            style: TextStyle(
                                color: OnboardingPalette.muted,
                                fontSize: compact ? 12.5 : 13.5,
                                height: 1.26,
                                fontWeight: FontWeight.w500)),
                      ],
                    ])),
                const SizedBox(width: 8),
                mark,
              ]),
      ),
    );
  }
}

/// Rising bars show the four degrees of familiarity without scoring an answer.
class FamiliarityBadge extends StatelessWidget {
  const FamiliarityBadge(this.level, {super.key});
  final int level;
  @override
  Widget build(BuildContext context) => Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: const Color(0xFFEFF4FF),
            borderRadius: BorderRadius.circular(16)),
        child: SizedBox(
            height: 26,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 4; i++)
                  Container(
                      width: 5,
                      height: 8.0 + 6 * i,
                      margin: const EdgeInsets.symmetric(horizontal: 1.4),
                      decoration: BoxDecoration(
                          color: i < level
                              ? OnboardingPalette.blue
                              : const Color(0xFFD1DBEF),
                          borderRadius: BorderRadius.circular(6))),
              ],
            )),
      );
}

class SourceBadge extends StatelessWidget {
  const SourceBadge(this.source, {super.key});
  final String source;
  @override
  Widget build(BuildContext context) {
    if (source == 'friends_family') return const OnboardingBadge('👋');
    if (source == 'other') return const OnboardingBadge('💬');
    final instagram = source == 'instagram';
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: instagram
            ? const LinearGradient(
                begin: Alignment.bottomLeft,
                end: Alignment.topRight,
                colors: [
                    Color(0xFFFFC83C),
                    Color(0xFFED2466),
                    Color(0xFF783CCB)
                  ])
            : null,
        color: instagram
            ? null
            : source == 'youtube'
                ? const Color(0xFFFA202C)
                : const Color(0xFF171821),
      ),
      child: Icon(
          instagram
              ? Icons.camera_alt_outlined
              : source == 'youtube'
                  ? Icons.play_arrow_rounded
                  : Icons.music_note_rounded,
          size: 28,
          color: Colors.white),
    );
  }
}
