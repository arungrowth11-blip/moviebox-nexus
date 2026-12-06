import 'package:flutter_test/flutter_test.dart';
import 'package:moviebox_nexus/main.dart';

void main() {
  test('M3U parser extracts worldwide metadata and filters adult entries', () {
    const playlist = '\uFEFF#EXTM3U\r\n'
        '#EXTINF:-1 tvg-logo="https://example.com/logo.png" group-title="News" tvg-country="US" tvg-language="English",World News\r\n'
        '#EXTVLCOPT:http-user-agent=TestAgent\r\n'
        'https://example.com/live.m3u8\r\n'
        '#EXTINF:-1 group-title="Adult",Adult Channel\r\n'
        'https://example.com/adult.m3u8\r\n'
        '#EXTINF:-1 group-title="Broken",Invalid Scheme\r\n'
        'rtmp://example.com/not-http\r\n';
    final channels = parseM3uPlaylist(playlist);
    expect(channels, hasLength(1));
    expect(channels.single['name'], 'World News');
    expect(channels.single['country'], 'US');
    expect(channels.single['language'], 'English');
    expect(channels.single['group'], 'News');
  });

  test('Meta.fromJson safely parses catalog metadata and defaults', () {
    final meta = Meta.fromJson({
      'id': 'tt1234567',
      'name': 'Sample Film',
      'type': 'movie',
      'releaseInfo': '2025-10-01',
      'genres': ['Drama', 'Thriller'],
    });

    expect(meta.id, 'tt1234567');
    expect(meta.name, 'Sample Film');
    expect(meta.year, '2025');
    expect(meta.genres, ['Drama', 'Thriller']);

    final fallbackMeta = Meta.fromJson({});
    expect(fallbackMeta.name, 'Untitled');
    expect(fallbackMeta.type, 'movie');
    expect(fallbackMeta.genres, isEmpty);
  });

  test('StreamLink ranks direct high-res streams above torrent-only results', () {
    final direct4k = StreamLink(
      url: 'https://cdn.example.com/video_2160p.m3u8',
      title: '4K Dual Hindi',
      addonName: 'DirectAddon',
      badge: '4K UHD',
    );
    final torrent1080 = StreamLink(
      infoHash: '0123456789abcdef0123456789abcdef01234567',
      title: '1080p Bluray',
      addonName: 'Torrentio',
      badge: 'TORRENT',
    );

    expect(direct4k.isDirect, isTrue);
    expect(direct4k.isTorrent, isFalse);
    expect(torrent1080.isDirect, isFalse);
    expect(torrent1080.isTorrent, isTrue);
    expect(direct4k.score, greaterThan(torrent1080.score));
  });
}
