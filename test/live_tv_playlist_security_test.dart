import 'package:flutter_test/flutter_test.dart';
import 'package:moviebox_nexus/src/iptv/playlist_security.dart';

void main() {
  group('playlistUriContainsCredentials', () {
    test('detects Xtream query credentials', () {
      final uri = Uri.parse(
        'https://provider.example/get.php?username=demo&password=secret&type=m3u_plus',
      );
      expect(playlistUriContainsCredentials(uri), isTrue);
    });

    test('detects URI user info and bearer-like tokens', () {
      expect(
        playlistUriContainsCredentials(
          Uri.parse('https://user:password@provider.example/playlist.m3u'),
        ),
        isTrue,
      );
      expect(
        playlistUriContainsCredentials(
          Uri.parse('https://provider.example/playlist.m3u?token=secret'),
        ),
        isTrue,
      );
    });

    test('detects Xtream live/movie/series path credentials', () {
      expect(
        playlistUriContainsCredentials(
          Uri.parse('https://provider.example/live/user/pass/100.ts'),
        ),
        isTrue,
      );
    });

    test('does not flag a public country playlist', () {
      expect(
        playlistUriContainsCredentials(
          Uri.parse('https://iptv-org.github.io/iptv/countries/in.m3u'),
        ),
        isFalse,
      );
    });
  });

  group('playlistUriTransportIsSecure', () {
    test('rejects credential-bearing HTTP playlist URLs', () {
      expect(
        playlistUriTransportIsSecure(
          Uri.parse('http://provider.example/get.php?username=u&password=p'),
        ),
        isFalse,
      );
    });

    test('accepts credential-bearing HTTPS playlist URLs', () {
      expect(
        playlistUriTransportIsSecure(
          Uri.parse('https://provider.example/get.php?username=u&password=p'),
        ),
        isTrue,
      );
    });

    test('detects credentials inside an imported M3U document', () {
      const playlist = '''
#EXTM3U
#EXTINF:-1,Premium Channel
https://provider.example/live/user/pass/100.ts
''';
      expect(playlistTextContainsCredentials(playlist), isTrue);
    });

    test('does not flag public M3U entries', () {
      const playlist = '''
#EXTM3U
#EXTINF:-1,Public Channel
http://public-broadcaster.example/live.m3u8
''';
      expect(playlistTextContainsCredentials(playlist), isFalse);
    });

    test('allows a public HTTP stream without credentials', () {
      expect(
        playlistUriTransportIsSecure(
          Uri.parse('http://public-broadcaster.example/live.m3u8'),
        ),
        isTrue,
      );
    });
  });
}
