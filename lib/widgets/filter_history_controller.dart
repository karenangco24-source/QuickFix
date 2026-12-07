import 'package:flutter/foundation.dart';

abstract class UndoableFilter {
  bool get canUndo;
  bool undo();
  void clear();
}

class FilterHistoryController<T> extends ChangeNotifier
    implements UndoableFilter {
  T? _selected;
  final List<T?> _history = [];

  T? get selected => _selected;

  @override
  bool get canUndo => _history.isNotEmpty;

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

  void reset([T? value]) {
    if (_history.isEmpty && _selected == value) return;
    _history.clear();
    _selected = value;
    notifyListeners();
  }

  @override
  void clear() => reset();
}