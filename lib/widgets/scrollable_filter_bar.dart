import 'package:flutter/material.dart';

/// One chip in a [ScrollableFilterBar]. A null [value] means "All".
class FilterOption<T> {
  const FilterOption({required this.label, required this.value});

  final String label;
  final T? value;
}

/// A single row of filter chips. If the chips are wider than the screen,
/// the row scrolls sideways. Compact chips fit more on screen, and the
/// selected chip is always scrolled fully into view.
class ScrollableFilterBar<T> extends StatefulWidget {
  const ScrollableFilterBar({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<FilterOption<T>> options;
  final T? selected;
  final ValueChanged<T?> onSelected;

  @override
  State<ScrollableFilterBar<T>> createState() => _ScrollableFilterBarState<T>();
}

class _ScrollableFilterBarState<T> extends State<ScrollableFilterBar<T>> {
  final Map<int, GlobalKey> _keys = {};

  GlobalKey _keyFor(int index) => _keys.putIfAbsent(index, () => GlobalKey());

  @override
  void initState() {
    super.initState();
    _scheduleScrollToSelected();
  }

  @override
  void didUpdateWidget(covariant ScrollableFilterBar<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) {
      _scheduleScrollToSelected();
    }
  }

  void _scheduleScrollToSelected() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final index =
          widget.options.indexWhere((o) => o.value == widget.selected);
      final chipContext = index < 0 ? null : _keys[index]?.currentContext;
      if (chipContext != null) {
        Scrollable.ensureVisible(
          chipContext,
          alignment: 0.5,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          for (var i = 0; i < widget.options.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            _chip(i, widget.options[i]),
          ],
        ],
      ),
    );
  }

  Widget _chip(int index, FilterOption<T> option) {
    final isSelected = option.value == widget.selected;
    return FilterChip(
      key: _keyFor(index),
      label: Text(
        option.label,
        style: TextStyle(
          fontSize: 13,
          // Bold as well as colored, so selection is not shown by color alone.
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      selected: isSelected,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      onSelected: (_) => widget.onSelected(option.value),
    );
  }
}