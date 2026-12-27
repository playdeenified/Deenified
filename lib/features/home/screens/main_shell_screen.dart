import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/router/app_router.dart';
import '../../../shared/widgets/recitation_bar.dart';

/// Main shell with a floating "liquid glass" bottom tab bar.
class MainShellScreen extends StatefulWidget {
  final Widget child;

  const MainShellScreen({super.key, required this.child});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  static const _items = <_NavItem>[
    _NavItem(icon: Icons.home_outlined, activeIcon: Icons.home, label: 'Home'),
    _NavItem(
      icon: Icons.menu_book_outlined,
      activeIcon: Icons.menu_book_rounded,
      label: 'Surah',
    ),
    _NavItem(
      icon: Icons.auto_awesome_outlined,
      activeIcon: Icons.auto_awesome,
      label: 'Trivia',
    ),
    _NavItem(
      icon: Icons.person_outline,
      activeIcon: Icons.person,
      label: 'Profile',
    ),
  ];

  final List<String> _routes = [
    AppRoutes.home,
    AppRoutes.surahs,
    AppRoutes.practice,
    AppRoutes.profile,
  ];

  // Active tab is derived from the current route so navigating here from
  // anywhere (e.g. tapping the profile avatar) keeps the bar in sync.
  int get _currentIndex {
    final loc = GoRouterState.of(context).uri.toString();
    final i = _routes.indexWhere((r) => loc.startsWith(r));
    return i < 0 ? 0 : i;
  }

  void _onTap(int index) {
    if (index != _currentIndex) {
      context.go(_routes[index]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.richBlack,
      body: previewAppStyle
          ? AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle.dark,
              child: widget.child,
            )
          : widget.child,
      extendBody: true,
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const RecitationBar(),
          previewAppStyle
              ? _GlassTabs(
                  items: _items, selected: _currentIndex, onSelect: _onTap)
              : _standardBar(),
        ]),
      ),
    );
  }

  Widget _standardBar() => ClipRRect(
        borderRadius: BorderRadius.circular(40),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .55),
              borderRadius: BorderRadius.circular(40),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.65),
                width: 1,
              ),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: 0.55),
                  Colors.white.withValues(alpha: 0.35),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.6),
                  blurRadius: 2,
                  spreadRadius: -1,
                  offset: const Offset(0, -1),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Glassy inner highlight at the top edge
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0),
                          Colors.white.withValues(alpha: 0.8),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(_items.length, (i) {
                    final item = _items[i];
                    final active = i == _currentIndex;
                    return _NavButton(
                      item: item,
                      active: active,
                      onTap: () => _onTap(i),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      );
}

class _NavItem {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.active,
    required this.onTap,
  });

  final _NavItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: active
                    ? AppColors.softGold.withValues(alpha: 0.45)
                    : Colors.transparent,
                shape: BoxShape.circle,
                boxShadow: active
                    ? [
                        BoxShadow(
                          color: AppColors.metallicGold.withValues(alpha: 0.25),
                          blurRadius: 12,
                          spreadRadius: 0,
                        ),
                      ]
                    : [],
              ),
              alignment: Alignment.center,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  active ? item.activeIcon : item.icon,
                  key: ValueKey(active),
                  size: 22,
                  color: active ? AppColors.heroBlack : AppColors.textTertiary,
                ),
              ),
            ),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              style: GoogleFonts.outfit(
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? AppColors.textPrimary : AppColors.textTertiary,
              ),
              child: Text(item.label),
            ),
          ],
        ),
      ),
    );
  }
}

/// The whole selection is one moving surface. The controls stay in place so
/// their hit targets and accessibility order remain stable while it moves.
class _GlassTabs extends StatefulWidget {
  const _GlassTabs(
      {required this.items, required this.selected, required this.onSelect});

  final List<_NavItem> items;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  State<_GlassTabs> createState() => _GlassTabsState();
}

class _GlassTabsState extends State<_GlassTabs> {
  double? _drag;
  static const _capsule = BorderRadius.all(Radius.circular(100));

  void _select(int index) {
    if (index == widget.selected) return;
    HapticFeedback.selectionClick();
    widget.onSelect(index);
  }

  @override
  Widget build(BuildContext context) {
    final contrast = MediaQuery.highContrastOf(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: _capsule,
        boxShadow: [
          BoxShadow(
              color: Color(0x20555470),
              blurRadius: 22,
              offset: Offset(0, 8),
              spreadRadius: -4),
          BoxShadow(
              color: Color(0x14574D41),
              blurRadius: 5,
              offset: Offset(0, 2),
              spreadRadius: -1),
        ],
      ),
      child: ClipRRect(
        borderRadius: _capsule,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: CustomPaint(
            foregroundPainter: const _GlassEdge(),
            child: Container(
              height: 72,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: contrast ? Colors.white : null,
                gradient: contrast
                    ? null
                    : const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xCAFFFFFF),
                          Color(0x82FFFFFF),
                          Color(0x9AFFFFFF),
                          Color(0xB4FFFFFF)
                        ],
                        stops: [0, .32, .7, 1],
                      ),
              ),
              child: LayoutBuilder(builder: (context, constraints) {
                final count = widget.items.length;
                final width = constraints.maxWidth / count;
                final rtl = Directionality.of(context) == TextDirection.rtl;
                double indexAt(double dx) {
                  final index = ((dx / width) - .5).clamp(0.0, count - 1.0);
                  return rtl ? count - 1 - index : index;
                }

                final selected = _drag ?? widget.selected.toDouble();
                final left = (rtl ? count - 1 - selected : selected) * width;
                final target =
                    Rect.fromLTWH(left, 0, width, constraints.maxHeight);
                // An interrupted drag can still deliver onHorizontalDragEnd.
                return Listener(
                  onPointerCancel: (_) => _cancelDrag(),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onHorizontalDragStart: (d) =>
                        setState(() => _drag = indexAt(d.localPosition.dx)),
                    onHorizontalDragUpdate: (d) =>
                        setState(() => _drag = indexAt(d.localPosition.dx)),
                    onHorizontalDragCancel: _cancelDrag,
                    onHorizontalDragEnd: (_) {
                      final index = _drag?.round();
                      if (index == null) return;
                      setState(() => _drag = null);
                      _select(index);
                    },
                    child: Stack(
                      fit: StackFit.expand,
                      clipBehavior: Clip.none,
                      children: [
                        _indicator(target, reduceMotion),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: List.generate(count,
                              (i) => _tab(i, selected.round() == i, contrast)),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  void _cancelDrag() {
    if (_drag != null) setState(() => _drag = null);
  }

  Widget _indicator(Rect target, bool reduceMotion) =>
      TweenAnimationBuilder<Rect>(
        tween: _SelectionTween(target),
        duration: _drag != null || reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
        builder: (_, rect, child) =>
            Positioned.fromRect(rect: rect, child: child!),
        child: const DecoratedBox(
          key: ValueKey('selected-tab-pill'),
          decoration: BoxDecoration(
            borderRadius: _capsule,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFDC62), Color(0xFFFFC72E), Color(0xFFFFBB20)],
              stops: [0, .38, 1],
            ),
            boxShadow: [
              BoxShadow(
                  color: Color(0x42E4A009),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                  spreadRadius: -2),
              BoxShadow(
                  color: Color(0x80FFFFFF),
                  blurRadius: 1,
                  offset: Offset(0, -1)),
            ],
          ),
        ),
      );

  Widget _tab(int i, bool active, bool contrast) {
    final item = widget.items[i];
    final ink =
        active || contrast ? AppColors.heroBlack : const Color(0xFF49546C);
    return Expanded(
      child: Semantics(
        button: true,
        selected: widget.selected == i,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _select(i),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(active ? item.activeIcon : item.icon, color: ink, size: 24),
            const SizedBox(height: 2),
            Flexible(
                child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(item.label,
                        maxLines: 1,
                        style: GoogleFonts.outfit(
                            fontSize: 12,
                            height: 1.18,
                            fontWeight:
                                active ? FontWeight.w700 : FontWeight.w600,
                            color: ink)))),
          ]),
        ),
      ),
    );
  }
}

/// Give the leading edge a small head start and let the trailing edge catch up.
class _SelectionTween extends Tween<Rect> {
  _SelectionTween(Rect target) : super(begin: target, end: target);
  @override
  Rect lerp(double t) {
    final rect = Rect.lerp(begin, end, t)!;
    final distance = (begin!.center.dx - end!.center.dx).abs();
    final stretch = distance.clamp(0.0, 88.0) * .38 * t * (1 - t);
    return Rect.fromCenter(
        center: rect.center,
        width: rect.width + 2 * stretch,
        height: rect.height - stretch * .34);
  }
}

/// Bright upper lip and opposing reflections on the curved ends.
class _GlassEdge extends CustomPainter {
  const _GlassEdge();
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    const light = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xFFFFFFFF),
        Color(0x60FFFFFF),
        Color(0xEFFFFFFF),
        Color(0x38FFFFFF),
        Color(0xFFFFFFFF)
      ],
      stops: [0, .26, .51, .75, 1],
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..shader = light.createShader(rect);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            rect.deflate(.65), Radius.circular(size.height / 2)),
        paint);
  }

  @override
  bool shouldRepaint(_GlassEdge oldDelegate) => false;
}
