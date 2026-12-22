import 'package:flutter_test/flutter_test.dart';
import 'package:moviebox_nexus/src/player/safe_media3_headers.dart';

void main() {
  test('Media3 receives only non-sensitive transport headers', () {
    final safe = safeMedia3RequestHeaders(<String, String>{
      'Authorization': 'Bearer private-token',
      'Proxy-Authorization': 'Basic private-proxy-secret',
      'Cookie': 'session=private-cookie',
      'Set-Cookie': 'refresh=private-refresh',
      'Referer': 'https://private.example/token',
      'X-Provider-Token': 'private-provider-token',
      'User-Agent': 'MovieBoxNexus/1.2',
      'Accept': '*/*',
      'Range': 'bytes=0-',
      'X-MovieBox-Torrent-Stream': 'true',
    });

    expect(safe, <String, String>{
      'User-Agent': 'MovieBoxNexus/1.2',
      'Accept': '*/*',
      'Range': 'bytes=0-',
      'X-MovieBox-Torrent-Stream': 'true',
    });
    expect(safe.values.join(' '), isNot(contains('private')));
  });
}
