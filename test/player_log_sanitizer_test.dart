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
        '/storage/ABCD-1234/private-drm-license.bin '
        '192.0.2.10',
      );
      expect(result, isNot(contains('magnet:?')));
      expect(
        result,
        isNot(contains('0123456789012345678901234567890123456789')),
      );
      expect(result, isNot(contains('private')));
      expect(result, isNot(contains('2001:db8')));
      expect(result, isNot(contains('/data/user')));
      expect(result, isNot(contains('/storage/ABCD-1234')));
      expect(result, isNot(contains('192.0.2.10')));
    });

    test('redacts account keys, bearer tokens and JWTs outside URLs', () {
      const bearer = 'private-bearer-token-value';
      const jwt = 'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJwcml2YXRlIn0.signaturevalue';
      final result = sanitizeMovieBoxLogMessage(
        'username=private-user pass=private-pass sig=private-signature '
        'hmac=private-hmac sessionid=private-session '
        'subscription=private-subscription access_token=private-access '
        'refresh_token=private-refresh\n'
        'Cookie: session=private-cookie; auth=private-cookie-one\n'
        'Set-Cookie: refresh=private-set-cookie; HttpOnly; Secure\n'
        'Cookie: sid=private-cookie-two; auth=private-cookie-three\n'
        'Proxy-Authorization: Basic private-proxy-auth\n'
        'X-DRM-License: private-license-secret\n'
        'X-DRM-License-URL: https://licence.example/private-key\n'
        'Licence-Key: private-licence-key\n'
        'session_cookie=private-session-cookie\n'
        'cookie_token=private-cookie-token\n'
        'Bearer $bearer $jwt',
      );
      for (final secret in [
        'private-user',
        'private-pass',
        'private-signature',
        'private-hmac',
        'private-session',
        'private-subscription',
        'private-access',
        'private-refresh',
        'private-cookie',
        'private-set-cookie',
        'private-proxy-auth',
        'private-cookie-two',
        'private-cookie-three',
        'private-license-secret',
        'private-licence-key',
        'licence.example',
        'private-key',
        'private-session-cookie',
        'private-cookie-token',
        bearer,
        jwt,
      ]) {
        expect(result, isNot(contains(secret)));
      }
    });
    test('keeps useful non-sensitive diagnostic context', () {
      final result = sanitizeMovieBoxLogMessage(
        'Media3 setup timed out after 20 seconds',
      );
      expect(result, 'Media3 setup timed out after 20 seconds');
    });
  });
}
