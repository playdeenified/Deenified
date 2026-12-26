import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class HoldToReveal extends StatefulWidget {
  const HoldToReveal({super.key, required this.onReveal});

  final VoidCallback onReveal;

  @override
  State<HoldToReveal> createState() => _HoldToRevealState();
}

class _HoldToRevealState extends State<HoldToReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress;
  late final AppLifecycleListener _lifecycle;
  int? _pointer;

  @override
  void initState() {
    super.initState();
    _progress = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
      // Reduce Motion shouldn't turn a press into an instant reveal.
      animationBehavior: AnimationBehavior.preserve,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _reveal();
      });
    _lifecycle = AppLifecycleListener(onInactive: _cancel, onHide: _cancel);
  }

  @override
  void dispose() {
    // The original pointer can lift after the results replaced this button.
    _pointer = null;
    _lifecycle.dispose();
    _progress.dispose();
    super.dispose();
  }

  void _cancel() {
    _pointer = null;
    _progress.reset();
  }

  void _reveal() {
    if (ModalRoute.isCurrentOf(context) == false ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      _cancel();
      return;
    }
    HapticFeedback.mediumImpact();
    widget.onReveal();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Who was it?',
      hint: 'Hold to reveal the impostors and secret word',
      onLongPress: _reveal,
      excludeSemantics: true,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (event) {
          if (_pointer != null) return;
          _pointer = event.pointer;
          _progress.forward(from: 0);
        },
        onPointerMove: (event) {
          if (_pointer == event.pointer &&
              !context.size!.contains(event.localPosition)) {
            _cancel();
          }
        },
        onPointerCancel: (event) {
          if (_pointer == event.pointer) _cancel();
        },
        onPointerUp: (event) {
          if (_pointer == event.pointer) _cancel();
        },
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFF301318),
            border: Border.all(color: const Color(0xFF903541), width: 1.5),
            borderRadius: BorderRadius.circular(22),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _progress,
                builder: (_, child) => FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: _progress.value,
                  child: child,
                ),
                child: const ColoredBox(color: Color(0xFF932B3B)),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 17, horizontal: 14),
              child: Text('Who was it? Hold',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Color(0xFFFFCFD3),
                      fontSize: 19,
                      fontWeight: FontWeight.w800)),
            ),
          ]),
        ),
      ),
    );
  }
}
