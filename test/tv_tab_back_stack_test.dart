import 'package:flutter_test/flutter_test.dart';
import 'package:moviebox_nexus/src/platform/tv_tab_back_stack.dart';

void main() {
  group('TvTabBackStack', () {
    test('Back returns through previous tabs in reverse order', () {
      final history = TvTabBackStack();
      history.recordTransition(0, 4);
      history.recordTransition(4, 1);

      expect(history.popPrevious(1), 4);
      expect(history.popPrevious(4), 0);
      expect(history.popPrevious(0), isNull);
    });

    test('same-tab selections do not create Back entries', () {
      final history = TvTabBackStack();
      history.recordTransition(2, 2);
      expect(history.length, 0);
      expect(history.popPrevious(2), isNull);
    });

    test('history is bounded for long-running TV sessions', () {
      final history = TvTabBackStack(maxEntries: 3);
      history.recordTransition(0, 1);
      history.recordTransition(1, 2);
      history.recordTransition(2, 3);
      history.recordTransition(3, 4);

      expect(history.length, 3);
      expect(history.popPrevious(4), 3);
      expect(history.popPrevious(3), 2);
      expect(history.popPrevious(2), 1);
      expect(history.popPrevious(1), isNull);
    });
  });
}
