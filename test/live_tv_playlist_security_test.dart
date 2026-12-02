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

    test(
      'detects normalized credential keys, fragments and opaque path tokens',
      () {
        expect(
          playlistUriContainsCredentials(
            Uri.parse('https://provider.example/get.php?api-key=private'),
          ),
          isTrue,
        );
        expect(
          playlistUriContainsCredentials(
            Uri.parse(
              'https://provider.example/playlist.m3u#access_token=private',
            ),
          ),
          isTrue,
        );
        expect(
          playlistUriContainsCredentials(
            Uri.parse(
              'https://provider.example/live/u/p/1.ts?refresh_token=private',
            ),
          ),
          isTrue,
        );
        expect(
          playlistUriContainsCredentials(
            Uri.parse(
              'https://addon.example/v3/manifest/0123456789abcdef0123456789abcdef.json',
            ),
          ),
          isTrue,
        );
      },
    );

    test('does not flag a public country playlist', () {
      expect(
        playlistUriContainsCredentials(
          Uri.parse('https://iptv-org.github.io/iptv/countries/in.m3u'),
        ),
        isFalse,
      );
    });
  });

  group('public playlist cache boundary', () {
    test('allows clean public feed documents', () {
      const feed = '''
#EXTM3U
#EXTINF:-1 tvg-id="news.in",Public News
https://broadcaster.example/live.m3u8
''';
      expect(publicPlaylistDocumentIsCacheable(feed), isTrue);
    });

    test('rejects feeds with credential-bearing stream URLs', () {
      const feed = '''
#EXTM3U
#EXTINF:-1,Private Provider
https://provider.example/live/user/private-pass/100.ts
''';
      expect(publicPlaylistDocumentIsCacheable(feed), isFalse);
    });

    test('rejects Cookie, Set-Cookie and Authorization directives', () {
      const feed = '''
#EXTM3U
#EXTINF:-1,Private Provider
#EXTHTTP:{"Cookie":"sid=private-cookie; auth=private-cookie-two"}
https://provider.example/live.m3u8
''';
      expect(publicPlaylistDocumentIsCacheable(feed), isFalse);
    });

    test('rejects malformed authentication directives', () {
      expect(
        publicPlaylistDocumentIsCacheable(
          '#EXTM3U\n#EXTHTTP:{invalid}\nhttps://feed.example/live.m3u8',
        ),
        isFalse,
      );
    });

    test('rejects empty feed documents', () {
      expect(publicPlaylistDocumentIsCacheable('  \n'), isFalse);
    });
  });

  group('mediaManifestDeclaresProtection', () {
    test('detects HLS AES-encrypted media keys', () {
      expect(
        mediaManifestDeclaresProtection(
          '#EXTM3U\n#EXT-X-KEY:METHOD=AES-128,URI="key.bin"\n',
        ),
        isTrue,
      );
    });

    test('detects Widevine and DASH ContentProtection declarations', () {
      expect(
        mediaManifestDeclaresProtection(
          '<MPD><ContentProtection schemeIdUri="urn:uuid:edef8ba9-79d6-4ace-a3c8-27dcd51d21ed">Widevine</ContentProtection></MPD>',
        ),
        isTrue,
      );
    });

    test('allows clear HLS and unprotected DASH manifests', () {
      expect(
        mediaManifestDeclaresProtection('#EXTM3U\n#EXTINF:6,\nsegment.ts\n'),
        isFalse,
      );
      expect(
        mediaManifestDeclaresProtection(
          '<MPD><Period><AdaptationSet /></Period></MPD>',
        ),
        isFalse,
      );
    });

    test('does not classify an explicit HLS METHOD=NONE as encrypted', () {
      expect(
        mediaManifestDeclaresProtection('#EXTM3U\n#EXT-X-KEY:METHOD=NONE\n'),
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

    test('detects Authorization and Cookie inside EXTHTTP directives', () {
      const playlist = '''#EXTM3U
#EXTINF:-1,Provider channel
#EXTHTTP:{"Authorization":"Bearer private-token","Cookie":"session=private-cookie"}
https://provider.example/live.m3u8
''';
      expect(playlistTextContainsCredentials(playlist), isTrue);
    });

    test('allows benign User-Agent and Referer EXTHTTP directives', () {
      const playlist = '''#EXTM3U
#EXTINF:-1,Public channel
#EXTHTTP:{"User-Agent":"MovieBox","Referer":"https://broadcaster.example/"}
https://broadcaster.example/live.m3u8
''';
      expect(playlistTextContainsCredentials(playlist), isFalse);
    });

    test('rejects malformed EXTHTTP directives', () {
      expect(
        playlistTextContainsCredentials('#EXTM3U\n#EXTHTTP:{invalid}\n'),
        isTrue,
      );
      expect(
        playlistTextHasMalformedAuthDirective('#EXTM3U\n#EXTHTTP:{invalid}\n'),
        isTrue,
      );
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
