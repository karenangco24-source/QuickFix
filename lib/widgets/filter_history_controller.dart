import 'package:flutter/foundation.dart';

/// Lets the navigation undo filter-chip taps without knowing the chip type.
abstract class UndoableFilter {
  /// True when there is an earlier chip selection to go back to.
  bool get canUndo;

  /// Goes back to the previously selected chip. Returns false if there was
  /// nothing to undo.
  bool undo();

  /// Back to "All", with no history.
  void clear();
}

/// Remembers which filter chip is selected AND the chips selected before it,
/// so the back arrow can undo chip taps one by one:
/// All -> Report Submitted -> Status Update ... back -> Report Submitted
/// -> back -> All.
class FilterHistoryController<T> extends ChangeNotifier
    implements UndoableFilter {
  T? _selected;
  final List<T?> _history = [];

  /// The selected chip. Null means "All".
  T? get selected => _selected;

  @override
  bool get canUndo => _history.isNotEmpty;

  /// Called when a chip is tapped.
  void select(T? value) {
    if (value == _selected) return;
    _history.add(_selected);
    _selected = value;
    notifyListeners();
  }

  @override
  bool undo() {
    if (_history.isEmpty) return false;
    _selected = _history.removeLast();
    notifyListeners();
    return true;
  }

  /// Sets a starting chip with no history (e.g. when opened from Home).
  void reset([T? value]) {
    if (_history.isEmpty && _selected == value) return;
    _history.clear();
    _selected = value;
    notifyListeners();
  }

  @override
  void clear() => reset();
}