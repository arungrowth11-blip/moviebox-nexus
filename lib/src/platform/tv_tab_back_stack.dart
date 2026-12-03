/// Bounded Back history for TV-style tab navigation.
class TvTabBackStack {
  TvTabBackStack({this.maxEntries = 16}) : assert(maxEntries > 0);

  final int maxEntries;
  final List<int> _history = <int>[];

  void recordTransition(int currentTab, int nextTab) {
    if (currentTab == nextTab) return;
    _history.add(currentTab);
    if (_history.length > maxEntries) {
      _history.removeRange(0, _history.length - maxEntries);
    }
  }

  int? popPrevious(int currentTab) {
    while (_history.isNotEmpty) {
      final previous = _history.removeLast();
      if (previous != currentTab) return previous;
    }
    return null;
  }

  int get length => _history.length;
}
