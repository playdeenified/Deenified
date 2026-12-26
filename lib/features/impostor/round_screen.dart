import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'impostor_game.dart';
import 'round_dashboard.dart';
import 'private_card.dart';
import 'round_glass.dart';
import 'round_result.dart';
import 'widgets.dart';

enum _Phase { handoff, entering, dashboard, result }

class RoundScreen extends StatefulWidget {
  const RoundScreen(
      {super.key,
      required this.round,
      required this.deck,
      required this.showSwipeCue});
  final ImpostorRound round;
  final ImpostorDeck deck;
  final bool showSwipeCue;

  @override
  State<RoundScreen> createState() => _RoundScreenState();
}

class _RoundScreenState extends State<RoundScreen>
    with SingleTickerProviderStateMixin {
  late final _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1650),
  );
  late ImpostorRound _round = widget.round;
  _Phase _phase = _Phase.handoff;
  int _number = 1;
  int _player = 0;
  bool _ready = false;
  bool _dealing = false;

  bool get _last => _player == _round.names.length - 1;

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  Future<void> _startRound() async {
    if (_phase != _Phase.handoff || !_last || !_ready) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
    } else {
      setState(() => _phase = _Phase.entering);
      await _entrance.forward(from: 0);
    }
    if (!mounted) return;
    setState(() => _phase = _Phase.dashboard);
    if (ModalRoute.isCurrentOf(context) == true &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      HapticFeedback.lightImpact();
    }
  }

  Future<void> _exit() async {
    if (_phase != _Phase.result) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: RoundGlass(
            radius: 28,
            blur: 24,
            tint: const Color(0xDE141414),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('End this round?',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 12),
                  const Text('You’ll keep your player names and settings.'),
                  const SizedBox(height: 20),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(
                      spacing: 6,
                      alignment: WrapAlignment.end,
                      children: [
                        TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Keep playing')),
                        FilledButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('End round')),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      if (leave != true || !mounted) return;
    }
    Navigator.of(context).pop();
  }

  void _nextPlayer() {
    if (_phase != _Phase.handoff || !_ready || _last) return;
    HapticFeedback.selectionClick();
    setState(() {
      _ready = false;
      _player++;
    });
  }

  Future<void> _replay() async {
    if (_dealing) return;
    setState(() => _dealing = true);
    final answer = await widget.deck.draw();
    if (!mounted) return;
    setState(() {
      _entrance.reset();
      _round = ImpostorRound.deal(
          names: _round.names,
          impostorCount: _round.impostors.length,
          previousSpeaker: _round.firstSpeaker,
          answer: answer,
          hints: _round.hints);
      _number++;
      _player = 0;
      _ready = false;
      _dealing = false;
      _phase = _Phase.handoff;
    });
  }

  @override
  Widget build(BuildContext context) {
    final entering = _phase == _Phase.entering;
    final finished = _phase == _Phase.result;
    return PopScope<void>(
      canPop: finished,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _exit();
      },
      child: !finished
          ? IgnorePointer(
              ignoring: entering,
              child: ExcludeSemantics(
                excluding: entering,
                child: Stack(fit: StackFit.expand, children: [
                  if (_phase == _Phase.handoff || entering)
                    AnimatedBuilder(
                      animation: _entrance,
                      builder: (_, child) {
                        final closing = const Interval(.13, .37,
                                curve: Curves.easeInOutCubic)
                            .transform(_entrance.value);
                        return Opacity(
                            opacity: 1 - closing,
                            child: Transform.scale(
                                scale: 1 - .15 * closing, child: child));
                      },
                      child: _cards(),
                    ),
                  if (_phase == _Phase.dashboard || entering)
                    RoundDashboard(
                      round: _round,
                      entrance: _entrance,
                      onExit: _exit,
                      onReveal: () => setState(() => _phase = _Phase.result),
                    ),
                ]),
              ),
            )
          : Scaffold(
              appBar: AppBar(
                  leadingWidth: 76,
                  leading: Center(
                      child: GameIconButton(
                          tooltip: 'Back',
                          onPressed: _exit,
                          icon: Icons.arrow_back_ios_new_rounded))),
              body: SafeArea(
                top: false,
                child: Column(children: [
                  Expanded(child: RoundResult(round: _round)),
                  GameFooter(
                      child: GameButton('Play again',
                          icon: Icons.replay_rounded,
                          onPressed: _dealing ? null : _replay)),
                ]),
              ),
            ),
    );
  }

  Widget _cards() => Scaffold(
        appBar: AppBar(
          leadingWidth: 76,
          leading:
              Center(child: RoundGlass(child: CloseButton(onPressed: _exit))),
          centerTitle: true,
          title: Text('Round $_number'),
        ),
        body: SafeArea(
            top: false,
            child: Column(children: [
              Expanded(child: _handoff()),
              GameFooter(
                  child: GameButton(
                _last ? 'Start round' : 'Next player',
                icon: _last
                    ? Icons.play_arrow_rounded
                    : Icons.arrow_forward_rounded,
                onPressed: _ready ? (_last ? _startRound : _nextPlayer) : null,
              )),
            ])),
      );

  Widget _handoff() => LayoutBuilder(builder: (context, bounds) {
        return SingleChildScrollView(
          key: ValueKey((_number, _player)),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: bounds.maxHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Eyebrow('CARD ${_player + 1} OF ${_round.names.length}'),
                  const SizedBox(height: 10),
                  _headline(_round.names[_player]),
                  const SizedBox(height: 24),
                  PrivateCard(
                    key: ValueKey((_number, _player)),
                    card: _round.cardFor(_player),
                    showSwipeCue:
                        widget.showSwipeCue && _number == 1 && _player == 0,
                    onReady: (ready) => setState(() => _ready = ready),
                    closing: _phase == _Phase.entering,
                  ),
                  const SizedBox(height: 24),
                  LinearProgressIndicator(
                      value: (_player + (_ready ? 1 : 0)) / _round.names.length,
                      minHeight: 5,
                      borderRadius: BorderRadius.circular(5),
                      color: GameColors.yellow,
                      backgroundColor: GameColors.edge),
                ],
              ),
            ),
          ),
        );
      });

  Widget _headline(String title) => Text(title,
      textAlign: TextAlign.center,
      style: Theme.of(context)
          .textTheme
          .headlineLarge
          ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -.8));
}
