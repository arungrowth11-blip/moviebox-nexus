import 'package:flutter_test/flutter_test.dart';
import 'package:moviebox_nexus/src/diagnostics/player_log_sanitizer.dart';

void main() {
  group('sanitizeMovieBoxLogMessage', () {
    test('redacts provider URLs and embedded query credentials', () {
      final result = sanitizeMovieBoxLogMessage(
        'Media3 failed https://provider.example/get.php?username=owner&password=secret',
      );
      expect(result, isNot(contains('provider.example')));
      expect(result, isNot(contains('owner')));
      expect(result, isNot(contains('secret')));
      expect(result, contains('<redacted URL>'));
    });

    test('redacts magnets, hashes, tokens, IP addresses and storage paths', () {
      final result = sanitizeMovieBoxLogMessage(
        'magnet:?xt=urn:btih:0123456789012345678901234567890123456789 '
        'token=private 2001:db8:85a3::8a2e:370:7334 '
        '/data/user/0/com.moviebox.nexus/files/report.json '
        '192.0.2.10',
      );
      expect(result, isNot(contains('magnet:?')));
      expect(result, isNot(contains('0123456789012345678901234567890123456789')));
      expect(result, isNot(contains('private')));
      expect(result, isNot(contains('2001:db8')));
      expect(result, isNot(contains('/data/user')));
      expect(result, isNot(contains('192.0.2.10')));
    });

    test('keeps useful non-sensitive diagnostic context', () {
      final result = sanitizeMovieBoxLogMessage(
        'Media3 setup timed out after 20 seconds',
      );
      expect(result, 'Media3 setup timed out after 20 seconds');
    });
  });
}
