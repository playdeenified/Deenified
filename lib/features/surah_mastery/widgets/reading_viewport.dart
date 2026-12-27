import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../providers/reading_progress.dart';

/// Index zero is the header. Ayahs are numbered from one, just like the API.
class ReadingViewport extends StatefulWidget {
  const ReadingViewport({
    super.key,
    required this.count,
    required this.builder,
    required this.onScrolled,
    this.initial,
  });

  final int count;
  final IndexedWidgetBuilder builder;
  final VoidCallback onScrolled;
  final ReadingPlace? initial;

  @override
  State<ReadingViewport> createState() => ReadingViewportState();
}

class ReadingViewportState extends State<ReadingViewport> {
  final _keys = <int, GlobalKey>{};
  late int _center;
  late ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    final place = widget.initial;
    _center = (place?.ayah ?? 0).clamp(0, widget.count);
    _scroll = ScrollController(
        keepScrollOffset: false,
        initialScrollOffset: _center == 0 ? 0 : -place!.top);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  ({int ayah, double top})? capture() {
    final viewport = context.findRenderObject() as RenderBox?;
    if (viewport == null || !viewport.hasSize) return null;
    // Ignore small slivers of the previous ayah at the top.
    final focus = viewport.size.height * .22;
    ({int ayah, double top})? first;
    for (final entry in _keys.entries) {
      final box = entry.value.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached || !box.hasSize) continue;
      final top = box.localToGlobal(Offset.zero, ancestor: viewport).dy;
      if (!top.isFinite ||
          top + box.size.height <= 0 ||
          top >= viewport.size.height) {
        continue;
      }
      final position = (ayah: entry.key, top: top);
      if (top <= focus && top + box.size.height > focus) return position;
      if (first == null || top < first.top) first = position;
    }
    return first;
  }

  void follow(int ayah) {
    if (ayah < 1 || ayah > widget.count) return;
    final target = _keys[ayah]?.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(target,
          alignment: .2,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut);
    } else {
      // Audio may have advanced far beyond the rendered rows in the background.
      setState(() {
        _center = ayah;
        _scroll.dispose();
        _scroll = ScrollController(keepScrollOffset: false);
      });
    }
  }

  Widget _row(BuildContext context, int index) {
    final child = widget.builder(context, index);
    if (index == 0) {
      return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md), child: child);
    }
    return SizedBox(
        key: _keys.putIfAbsent(index, () => GlobalKey()), child: child);
  }

  @override
  Widget build(BuildContext context) {
    // Lay out from the saved ayah in both directions. No estimates or render
    // pass over the previous 285 variable-height cards are needed.
    final centerKey = ValueKey(_center);
    return NotificationListener<ScrollNotification>(
      onNotification: (notice) {
        if (notice.depth == 0 &&
            (notice is ScrollUpdateNotification ||
                notice is ScrollEndNotification)) {
          widget.onScrolled();
        }
        return false;
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: CustomScrollView(
          key: ObjectKey(_scroll),
          controller: _scroll,
          center: centerKey,
          slivers: [
            if (_center > 0)
              SliverList.builder(
                  itemCount: _center,
                  itemBuilder: (context, index) =>
                      _row(context, _center - 1 - index)),
            SliverList.builder(
                key: centerKey,
                itemCount: widget.count + 1 - _center,
                itemBuilder: (context, index) =>
                    _row(context, _center + index)),
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ],
        ),
      ),
    );
  }
}
