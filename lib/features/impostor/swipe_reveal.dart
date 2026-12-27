import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The answer stays in place. Only the glass cover moves.
class SwipeReveal extends StatefulWidget {
  const SwipeReveal({
    super.key,
    required this.cover,
    required this.underlay,
    required this.onChanged,
    this.showSwipeCue = false,
    this.compact = false,
  });

  final Widget cover;
  final Widget? underlay;
  final void Function(bool open, bool viewed) onChanged;

  final bool showSwipeCue;
  final bool compact;

  @override
  State<SwipeReveal> createState() => _SwipeRevealState();
}

class _SwipeRevealState extends State<SwipeReveal>
    with SingleTickerProviderStateMixin {
  late final AppLifecycleListener _lifecycle;
  late final AnimationController _lift;
  Timer? _accessibilityTimer;
  Offset? _origin;
  double _pickupOffset = 0;
  bool _cuePlayed = false;
  bool _cueActive = false;
  bool _visible = false;
  bool _viewed = false;

  double get _travel => widget.compact ? 88 : 152;
  double get _radius => widget.compact ? 16 : 32;

  @override
  void initState() {
    super.initState();
    _lift = AnimationController(vsync: this);
    _lifecycle = AppLifecycleListener(onInactive: _reset, onHide: _reset);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_cuePlayed || !widget.showSwipeCue) return;
    _cuePlayed = true;
    if (!MediaQuery.disableAnimationsOf(context)) _playSwipeCue();
  }

  // Move just the cover, without rendering a role or counting a view.
  Future<void> _playSwipeCue() async {
    _cueActive = true;
    await _lift.animateTo((widget.compact ? 17 : 34) / _travel,
        duration: const Duration(milliseconds: 1400),
        curve: const Interval(.32, 1, curve: Curves.easeInOutCubic));
    await _lift.animateBack(0,
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeInOutCubic);
    _cueActive = false;
  }

  void _stopCue() {
    if (!_cueActive) return;
    _cueActive = false;
    _lift.stop();
  }

  void _startDrag(DragDownDetails details) {
    // Pick up from the current position if the player swipes mid-cue.
    _pickupOffset =
        (_cueActive || widget.compact) ? _lift.value * _travel : 0.0;
    if (widget.compact) _lift.stop();
    _stopCue();
    _origin = details.globalPosition;
  }

  @override
  void dispose() {
    _accessibilityTimer?.cancel();
    _lifecycle.dispose();
    _lift.dispose();
    super.dispose();
  }

  void _setVisible(bool visible) {
    // A shallow peek can uncover the edge before the answer is legible.
    final viewed =
        _viewed || (visible && _lift.value >= (widget.compact ? .75 : .95));
    if (visible == _visible && viewed == _viewed) return;
    if (viewed && !_viewed) HapticFeedback.selectionClick();
    setState(() {
      _visible = visible;
      _viewed = viewed;
    });
    widget.onChanged(visible, viewed);
  }

  void _reset() {
    _stopCue();
    _origin = null;
    _accessibilityTimer?.cancel();
    // Remove the secret immediately, even while the cover slides back down.
    _setVisible(false);
    if (_lift.value > 0 && !_lift.isAnimating) {
      _lift.animateTo(0,
          duration: Duration(milliseconds: widget.compact ? 340 : 180),
          curve: widget.compact ? Curves.easeOutQuart : Curves.easeOutCubic);
    }
  }

  void _drag(DragUpdateDetails details) {
    final start = _origin;
    if (start == null ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    final delta = start - details.globalPosition;
    // The vertical recognizer has already won the gesture. A small diagonal
    // movement should not snap a partially lifted sample back to zero.
    final dy = widget.compact || delta.dy > delta.dx.abs() ? delta.dy : 0.0;
    _lift.value = ((dy + _pickupOffset) / _travel).clamp(0.0, 1.0);
    // Keep small accidental movements private, even to screen readers.
    _setVisible(widget.compact ? dy > 0 && _lift.value > .16 : dy > 36);
  }

  void _accessibleReveal() {
    if (_visible) return _reset();
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    _stopCue();
    _lift.value = 1;
    _setVisible(true);
    _accessibilityTimer = Timer(const Duration(seconds: 5), _reset);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      hint: _visible
          ? 'Double tap to hide'
          : 'Double tap to reveal for five seconds',
      onTap: _accessibleReveal,
      child: Listener(
        onPointerCancel: (_) => _reset(),
        onPointerUp: (_) => _reset(),
        child: GestureDetector(
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onVerticalDragDown: _startDrag,
          onVerticalDragUpdate: _drag,
          onVerticalDragEnd: (_) => _reset(),
          onVerticalDragCancel: _reset,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_radius),
            child: Stack(
              fit: StackFit.passthrough,
              children: [
                Positioned.fill(
                    child: ColoredBox(
                        color: widget.compact
                            ? const Color(0xFFFFD531)
                            : const Color(0x3D241D0F))),
                if (widget.showSwipeCue && !widget.compact)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 72,
                    child: AnimatedBuilder(
                      animation: _lift,
                      builder: (_, child) => _cueActive && _lift.value > 0
                          ? child!
                          : const SizedBox.shrink(),
                      child: ClipPath(
                        clipper: _UncoveredArea(_lift, _travel, _radius),
                        child: const ColoredBox(color: Color(0xFFFFD531)),
                      ),
                    ),
                  ),
                if (_visible && widget.underlay != null)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: _travel + 32,
                    child: ClipPath(
                      clipper: _UncoveredArea(_lift, _travel, _radius),
                      child: widget.underlay!,
                    ),
                  ),
                AnimatedBuilder(
                  animation: _lift,
                  builder: (_, child) => Transform.translate(
                    offset: Offset(0, -_travel * _lift.value),
                    child: child,
                  ),
                  child: DecoratedBox(
                    key: const ValueKey('sliding-cover'),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(_radius),
                      boxShadow: const [
                        BoxShadow(
                            color: Colors.black38,
                            offset: Offset(0, 4),
                            blurRadius: 9)
                      ],
                    ),
                    child: widget.cover,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Only paint the exposed strip. Neither the answer nor its role color
// should bleed through the translucent cover during a partial swipe.
class _UncoveredArea extends CustomClipper<Path> {
  _UncoveredArea(this.lift, this.travel, this.radius) : super(reclip: lift);
  final Animation<double> lift;
  final double travel;
  final double radius;

  @override
  Path getClip(Size size) {
    final y = size.height - travel * lift.value;
    final corner = Radius.circular(radius);
    return Path()
      ..moveTo(0, y - radius)
      ..arcToPoint(Offset(radius, y), radius: corner, clockwise: false)
      ..lineTo(size.width - radius, y)
      ..arcToPoint(Offset(size.width, y - radius),
          radius: corner, clockwise: false)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_UncoveredArea old) =>
      old.lift != lift || old.travel != travel || old.radius != radius;
}

/// The word and the impostor badge share the same fixed position in the
/// game and its smaller onboarding example. Hints are impostor-only.
class CardUnderlay extends StatelessWidget {
  const CardUnderlay(
      {super.key, required this.word, this.hint, this.compact = false})
      : assert(word == null || hint == null);

  final String? word;
  final String? hint;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final impostor = word == null;
    final ink = impostor ? Colors.white : const Color(0xFF241806);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: impostor
              ? const [Color(0xEAC02846), Color(0xDB6A0E27), Color(0xED922239)]
              : const [Color(0xF7FFF0A5), Color(0xEEFFD431), Color(0xEDFFBC25)],
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            compact ? 5 : 14, 40, compact ? 5 : 14, compact ? 14 : 26),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (!compact || !impostor) ...[
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(
                    impostor ? Icons.visibility_off_rounded : Icons.key_rounded,
                    size: compact ? 16 : 18,
                    color: ink),
                if (!compact) ...[
                  const SizedBox(width: 6),
                  Text(impostor ? 'YOU ARE AN' : 'YOUR WORD',
                      style: type.labelMedium?.copyWith(
                          color: ink,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.6)),
                ],
              ]),
              const SizedBox(height: 5),
            ],
            Text(word ?? (compact ? 'IMPOSTOR' : 'Impostor'),
                style: (compact
                        ? (impostor ? type.titleSmall : type.titleLarge)
                        : type.headlineLarge)
                    ?.copyWith(
                        fontWeight: FontWeight.w900, height: 1.12, color: ink)),
            if (impostor && hint != null) ...[
              const SizedBox(height: 7),
              DecoratedBox(
                decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(20)),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                      horizontal: compact ? 5 : 13, vertical: compact ? 3 : 6),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.lightbulb_rounded,
                        color: const Color(0xFFFFDD58),
                        size: compact ? 13 : 17),
                    const SizedBox(width: 4),
                    if (!compact) ...[
                      Text('HINT',
                          style: type.labelSmall?.copyWith(
                              color: const Color(0xFFFFDD58),
                              fontWeight: FontWeight.w800)),
                      const SizedBox(width: 7),
                    ],
                    Text(hint!,
                        style: (compact ? type.labelMedium : type.titleMedium)
                            ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}
