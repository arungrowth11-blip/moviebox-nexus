import 'package:flutter_test/flutter_test.dart';
import 'package:moviebox_nexus/src/iptv/xmltv_epg.dart';

void main() {
  test('parses current and next programmes with XMLTV UTC offsets', () {
    const feed = '''<tv>
<programme channel="news.in" start="20261201120000 +0000" stop="20261201130000 +0000"><title>Current &amp; Live</title></programme>
<programme channel="news.in" start="20261201130000 +0000" stop="20261201140000 +0000"><title>Next Bulletin</title></programme>
</tv>''';
    final parsed = parseXmlTvNowNext(
      feed,
      now: DateTime.utc(2026, 12, 1, 12, 30),
    );
    expect(parsed['news.in']?['now'], 'Current & Live');
    expect(parsed['news.in']?['next'], 'Next Bulletin');
  });
  test('ignores malformed timestamps', () {
    expect(
      parseXmlTvNowNext(
        '<programme channel="x" start="bad" stop="bad"><title>x</title></programme>',
        now: DateTime.utc(2026),
      ),
      isEmpty,
    );
  });
}
