import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:moviebox_nexus/src/diagnostics/github_diagnostics_uploader.dart';

void main() {
  group('GitHubDiagnosticsUploader configuration', () {
    test('remains disabled until both public settings are supplied', () {
      expect(
        GitHubDiagnosticsUploader(
          clientId: '',
          repository: 'owner/private-diagnostics',
        ).isConfigured,
        isFalse,
      );
      expect(
        GitHubDiagnosticsUploader(
          clientId: 'public-client-id',
          repository: '',
        ).isConfigured,
        isFalse,
      );
    });

    test('accepts a configured private repository identifier', () {
      expect(
        GitHubDiagnosticsUploader(
          clientId: 'public-client-id',
          repository: 'owner/private-diagnostics',
        ).isConfigured,
        isTrue,
      );
    });

    test('rejects a URL or path where owner/repository is required', () {
      for (final invalid in [
        'https://github.com/owner/private-diagnostics',
        'owner',
        '../private-diagnostics',
        'owner/..',
        'owner/.',
        '-owner/private-diagnostics',
        'owner/-private-diagnostics',
        'owner//private-diagnostics',
        'owner/private-diagnostics/path',
      ]) {
        expect(
          GitHubDiagnosticsUploader(
            clientId: 'public-client-id',
            repository: invalid,
          ).isConfigured,
          isFalse,
          reason: invalid,
        );
      }
    });
    test('sanitized report validator accepts a clean report', () {
      expect(
        () => GitHubDiagnosticsUploader.validateSanitizedReport(
          '{"schemaVersion":1,"events":[{"event":"playback_failure"}]}',
        ),
        returnsNormally,
      );
    });

    test(
      'sanitized report validator rejects private source and device data',
      () {
        const forbiddenValues = <String>[
          'Magnet:?xt=urn:btih:0123456789012345678901234567890123456789',
          'HTTPS://private.example/video.m3u8',
          'UDP://tracker.example:6969/announce',
          'token=private-value',
          'access_token=private-access',
          'refresh_token=private-refresh',
          'username=private-user',
          'pass=private-pass',
          'sig=private-signature',
          'hmac=private-hmac',
          'Bearer private-bearer-token',
          'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJwcml2YXRlIn0.signaturevalue',
          'Authorization: Bearer private-value',
          'Cookie: sid=private-cookie; auth=private-cookie-two',
          'Set-Cookie: refresh=private-set-cookie; HttpOnly; Secure',
          'X-DRM-License: private-license-secret',
          'Licence-Key: private-licence-key',
          'X-DRM-License-URL: https://licence.example/private-key',
          'session_cookie=private-session-cookie',
          'cookie_token=private-cookie-token',
          '/data/user/0/com.moviebox.nexus/files/private.json',
          '/storage/emulated/0/Download/private.mkv',
          '2001:db8:85a3::8a2e:370:7334',
        ];

        for (final value in forbiddenValues) {
          final report = '{"schemaVersion":1,"message":${jsonEncode(value)}}';
          expect(
            () => GitHubDiagnosticsUploader.validateSanitizedReport(report),
            throwsA(isA<StateError>()),
            reason: value,
          );
        }
      },
    );

    test('sanitized report validator rejects unsupported schemas', () {
      expect(
        () => GitHubDiagnosticsUploader.validateSanitizedReport(
          '{"schemaVersion":2,"events":[]}',
        ),
        throwsA(isA<StateError>()),
      );
    });
  });
}
