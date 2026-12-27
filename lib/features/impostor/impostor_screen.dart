import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/router/app_router.dart';
import 'impostor_game.dart';
import 'round_glass.dart';
import 'round_screen.dart';
import 'widgets.dart';

// The root ProviderScope survives tab changes and is recreated on app launch.
final _swipeCuePendingProvider = StateProvider<bool>((ref) => true);

class ImpostorScreen extends ConsumerStatefulWidget {
  const ImpostorScreen({super.key});

  @override
  ConsumerState<ImpostorScreen> createState() => _ImpostorScreenState();
}

class _ImpostorScreenState extends ConsumerState<ImpostorScreen> {
  final _deck = ImpostorDeck();
  final _scroll = ScrollController();
  final _names = List.generate(minPlayers, (_) => TextEditingController());
  int _impostors = 1;
  bool _hints = false;
  bool _starting = false;

  List<String> get _roster =>
      List.generate(_names.length, (i) => playerName(_names[i].text, i));

  Set<int> get _duplicates {
    final first = <String, int>{};
    final duplicates = <int>{};
    for (final (i, name) in _roster.indexed) {
      final index = first.putIfAbsent(name.toLowerCase(), () => i);
      if (index != i) {
        duplicates.addAll([index, i]);
      }
    }
    return duplicates;
  }

  @override
  void dispose() {
    _scroll.dispose();
    for (final name in _names) {
      name.dispose();
    }
    super.dispose();
  }

  void _addPlayer() {
    if (_names.length >= maxPlayers) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    setState(() => _names.add(TextEditingController()));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 180), curve: Curves.easeOut);
      }
    });
  }

  void _removePlayer(int index) {
    if (_names.length <= minPlayers) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    setState(() {
      _names.removeAt(index).dispose();
      _impostors = math.min(_impostors, maxImpostors(_names.length));
    });
  }

  void _adjustImpostors(int delta) {
    final count = _impostors + delta;
    if (count < 1 || count > maxImpostors(_names.length)) return;
    HapticFeedback.selectionClick();
    setState(() => _impostors = count);
  }

  Future<void> _start() async {
    if (_starting || _duplicates.isNotEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _starting = true);
    final roster = _roster;
    final answer = await _deck.draw();
    if (!mounted) return;
    final round = ImpostorRound.deal(
        names: roster,
        impostorCount: _impostors,
        hints: _hints,
        answer: answer);
    setState(() => _starting = false);
    final cue = ref.read(_swipeCuePendingProvider.notifier);
    final showSwipeCue = cue.state;
    cue.state = false;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => GameTheme(
          child: RoundScreen(
              round: round, deck: _deck, showSwipeCue: showSwipeCue)),
    ));
  }

  @override
  Widget build(BuildContext context) => GameTheme(
        child: Builder(builder: _buildSetup),
      );

  Widget _buildSetup(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final duplicates = _duplicates;
    final textSize = MediaQuery.textScalerOf(context).scale(16);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        leadingWidth: 72,
        titleSpacing: 4,
        centerTitle: false,
        leading: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Center(
                child: GameIconButton(
              tooltip: 'Back',
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  // Opening Impostor directly leaves no previous tab.
                  context.go(AppRoutes.practice);
                }
              },
              color: GameColors.accent,
              icon: Icons.arrow_back_ios_new_rounded,
            ))),
        title: Row(children: [
          const CircleAvatar(radius: 5, backgroundColor: GameColors.yellow),
          const SizedBox(width: 10),
          Flexible(
              child: Text('Impostor',
                  style: type.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w800))),
        ]),
        actions: [
          GameIconButton(
            tooltip: 'How to play',
            color: GameColors.accent,
            onPressed: () => showRules(context),
            icon: Icons.help_outline_rounded,
          ),
          const SizedBox(width: 20),
        ],
      ),
      body: SafeArea(
        top: false,
        child: AbsorbPointer(
          absorbing: _starting,
          child: Center(
              child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: LayoutBuilder(builder: (context, bounds) {
              final narrow = bounds.maxWidth < 350;
              final columns = bounds.maxWidth < textSize * 16 + 54 ? 1 : 2;
              final inset = narrow ? 14.0 : 20.0;
              // With the keyboard up, let the whole page scroll so fields
              // are never trapped between the header and a fixed footer.
              final pinned = bounds.maxHeight >= 430 &&
                  textSize <= 22 &&
                  MediaQuery.viewInsetsOf(context).bottom == 0;
              final controls = _settings(context, duplicates.isEmpty);
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: inset),
                child: Column(children: [
                  Expanded(
                      child: CustomScrollView(
                    controller: _scroll,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      SliverToBoxAdapter(
                          child: Padding(
                        padding: const EdgeInsets.fromLTRB(2, 22, 0, 16),
                        child: Text('${_names.length} PLAYERS',
                            style: type.labelLarge?.copyWith(
                                color: GameColors.muted,
                                letterSpacing: 1.7,
                                fontWeight: FontWeight.w800)),
                      )),
                      SliverGrid.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          mainAxisExtent: math.max(58, textSize * 1.6 + 26),
                        ),
                        itemCount: _names.length,
                        itemBuilder: (_, i) => _NameTile(
                          key: ObjectKey(_names[i]),
                          index: i,
                          controller: _names[i],
                          duplicate: duplicates.contains(i),
                          onChanged: () => setState(() {}),
                          onRemove:
                              i < minPlayers ? null : () => _removePlayer(i),
                        ),
                      ),
                      if (_names.length < maxPlayers)
                        SliverToBoxAdapter(
                            child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: _AddPlayer(onTap: _addPlayer),
                        )),
                      const SliverToBoxAdapter(child: SizedBox(height: 20)),
                      if (!pinned) SliverToBoxAdapter(child: controls),
                    ],
                  )),
                  if (pinned) controls,
                ]),
              );
            }),
          )),
        ),
      ),
    );
  }

  Widget _settings(BuildContext context, bool validNames) {
    final type = Theme.of(context).textTheme;
    final label = type.titleMedium?.copyWith(fontWeight: FontWeight.w700);
    final limit = maxImpostors(_names.length);
    final canAdd = _impostors < limit;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (!validNames)
          const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text('Give each player a different name.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: GameColors.error))),
        RoundGlass(
            radius: 22,
            blur: 18,
            tint: const Color(0x8714110D),
            child: Material(
              color: Colors.transparent,
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
                  child: Row(children: [
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text('Impostors', style: label),
                          const SizedBox(height: 3),
                          Text(
                              canAdd
                                  ? 'Press + to add more'
                                  : 'Max $limit for ${_names.length} players',
                              style: type.bodySmall
                                  ?.copyWith(color: GameColors.muted)),
                        ])),
                    const SizedBox(width: 4),
                    _stepButton(-1, enabled: _impostors > 1),
                    SizedBox(
                        width: 38,
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('$_impostors',
                                textAlign: TextAlign.center,
                                style: type.headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.w800)))),
                    _stepButton(1, enabled: canAdd),
                  ]),
                ),
                const Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: previewAppStyle
                        ? AppColors.glassBorder
                        : Colors.white24),
                SwitchListTile.adaptive(
                  contentPadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
                  title: Text('Impostor Hints', style: label),
                  value: _hints,
                  activeTrackColor: GameColors.yellow,
                  activeThumbColor: GameColors.black,
                  onChanged: (v) => setState(() => _hints = v),
                ),
              ]),
            )),
        const SizedBox(height: 14),
        GameButton('Start game',
            onPressed: validNames && !_starting ? _start : null),
      ]),
    );
  }

  Widget _stepButton(int delta, {required bool enabled}) => IconButton.filled(
        tooltip: delta == 1 ? 'Increase impostors' : 'Decrease impostors',
        style: IconButton.styleFrom(
          backgroundColor: delta == 1 ? GameColors.yellow : GameColors.tint,
          foregroundColor: delta == 1 ? GameColors.black : GameColors.yellow,
          disabledForegroundColor:
              previewAppStyle ? Colors.black38 : Colors.white38,
          disabledBackgroundColor:
              (previewAppStyle ? Colors.black : Colors.white)
                  .withValues(alpha: .06),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        ),
        onPressed: enabled ? () => _adjustImpostors(delta) : null,
        icon: Icon(delta == 1 ? Icons.add_rounded : Icons.remove_rounded),
      );
}

class _NameTile extends StatelessWidget {
  const _NameTile(
      {super.key,
      required this.index,
      required this.controller,
      required this.duplicate,
      required this.onChanged,
      this.onRemove});

  final int index;
  final TextEditingController controller;
  final bool duplicate;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;
  static const _hats = ['👑', '🧢', '🎩'];

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
              color: duplicate ? GameColors.error : color, width: 1.5),
        );
    final style = Theme.of(context)
        .textTheme
        .titleMedium
        ?.copyWith(fontWeight: FontWeight.w600);
    return RoundGlass(
        radius: 18,
        rimOpacity: .3,
        gradientOpacity: .3,
        tint: const Color(0x8C1A1610),
        child: TextField(
          controller: controller,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          enableSuggestions: false,
          inputFormatters: [LengthLimitingTextInputFormatter(24)],
          style: style,
          cursorColor: GameColors.yellow,
          textAlignVertical: TextAlignVertical.center,
          onTapOutside: (_) => FocusScope.of(context).unfocus(),
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(
            enabledBorder: border(Colors.transparent),
            focusedBorder: border(GameColors.yellow.withValues(alpha: .55)),
            isDense: true,
            contentPadding: const EdgeInsets.only(left: 13),
            constraints: const BoxConstraints.expand(),
            hintText: 'Player ${index + 1}',
            hintStyle: style?.copyWith(
                color: previewAppStyle
                    ? GameColors.muted
                    : const Color(0xFFE5DFD5)),
            suffixIconConstraints:
                const BoxConstraints.tightFor(width: 44, height: 56),
            suffixIcon: onRemove == null
                ? ExcludeSemantics(
                    child: Center(
                        child: Text(_hats[index],
                            textScaler: TextScaler.noScaling,
                            style: const TextStyle(fontSize: 23))))
                : IconButton(
                    tooltip: 'Remove player ${index + 1}',
                    onPressed: onRemove,
                    icon: const Icon(Icons.close_rounded,
                        color: GameColors.muted, size: 20)),
          ),
        ));
  }
}

class _AddPlayer extends StatelessWidget {
  const _AddPlayer({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: CustomPaint(
          foregroundPainter: const _DashedBorder(),
          child: Material(
            color: previewAppStyle
                ? const Color(0xBBFFFFFF)
                : const Color(0x401C1307),
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(15, 7, 7, 7),
                child: Row(children: [
                  Expanded(
                      child: Text('Add Player',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                  color: GameColors.accent,
                                  fontWeight: FontWeight.w700))),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                        color: const Color(0x38FFD531),
                        borderRadius: BorderRadius.circular(13)),
                    child:
                        const Icon(Icons.add_rounded, color: GameColors.yellow),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

class _DashedBorder extends CustomPainter {
  const _DashedBorder();
  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()
      ..addRRect(RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1), const Radius.circular(18)));
    final paint = Paint()
      ..color =
          previewAppStyle ? const Color(0xFFBF8D29) : const Color(0xA1FFD970)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final metric = outline.computeMetrics().first;
    for (double start = 0; start < metric.length; start += 12) {
      canvas.drawPath(metric.extractPath(start, start + 6), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedBorder oldDelegate) => false;
}
