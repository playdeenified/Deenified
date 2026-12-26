import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'hold_to_reveal.dart';
import 'impostor_game.dart';
import 'round_dashboard.dart';
import 'round_result.dart';
import 'private_card.dart';
import 'widgets.dart';

enum _Phase { handoff, dashboard, result }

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

class _RoundScreenState extends State<RoundScreen> {
  late ImpostorRound _round = widget.round;
  _Phase _phase = _Phase.handoff;
  int _number = 1;
  int _player = 0;
  bool _ready = false;
  bool _dealing = false;

  bool get _last => _player == _round.names.length - 1;

  Future<void> _exit() async {
    if (_phase != _Phase.result) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('End this round?'),
          content: const Text('You’ll keep your player names and settings.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Keep playing')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('End round')),
          ],
        ),
      );
      if (leave != true || !mounted) return;
    }
    Navigator.of(context).pop();
  }

  void _nextPlayer() {
    if (!_ready || _last) return;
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
      _round = ImpostorRound.deal(
          names: _round.names,
          impostorCount: _round.impostors.length,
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
    final finished = _phase == _Phase.result;
    return PopScope<void>(
      canPop: finished,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _exit();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: _phase == _Phase.handoff
              ? CloseButton(onPressed: _exit)
              : IconButton(
                  tooltip: 'Back',
                  onPressed: _exit,
                  icon: const Icon(Icons.arrow_back_ios_new_rounded)),
          centerTitle: true,
          title: _phase == _Phase.handoff ? Text('Round $_number') : null,
          actions: [
            if (_phase == _Phase.dashboard)
              Padding(
                padding: const EdgeInsets.only(right: 20),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                      color: GameColors.tint,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFF59491D))),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.groups_rounded,
                          size: 20, color: GameColors.yellow),
                      const SizedBox(width: 7),
                      Text('${_round.names.length} players',
                          style: const TextStyle(
                              color: GameColors.yellow,
                              fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Column(children: [
            Expanded(
                child: switch (_phase) {
              _Phase.handoff => _handoff(),
              _Phase.dashboard => RoundDashboard(round: _round),
              _Phase.result => RoundResult(round: _round),
            }),
            GameFooter(
                child: switch (_phase) {
              _Phase.handoff when _last => const SizedBox(height: 58),
              _Phase.handoff => GameButton('Next player',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: _ready ? _nextPlayer : null),
              _Phase.dashboard => HoldToReveal(
                  onReveal: () => setState(() => _phase = _Phase.result)),
              _Phase.result => GameButton('Play again',
                  icon: Icons.replay_rounded,
                  onPressed: _dealing ? null : _replay),
            }),
          ]),
        ),
      ),
    );
  }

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
                    onComplete: _last
                        ? () => setState(() => _phase = _Phase.dashboard)
                        : null,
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
