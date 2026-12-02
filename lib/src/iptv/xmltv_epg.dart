/// Parses a bounded XMLTV feed into channel-keyed current/next titles.
Map<String, Map<String, String>> parseXmlTvNowNext(
  String xml, {
  DateTime? now,
}) {
  final current = (now ?? DateTime.now()).toUtc();
  DateTime? parseTime(String raw) {
    final match = RegExp(
      r'^(\d{14})(?:\s*([+-])(\d{2})(\d{2}))?',
    ).firstMatch(raw.trim());
    if (match == null) return null;
    final stamp = match.group(1)!;
    try {
      var value = DateTime.utc(
        int.parse(stamp.substring(0, 4)),
        int.parse(stamp.substring(4, 6)),
        int.parse(stamp.substring(6, 8)),
        int.parse(stamp.substring(8, 10)),
        int.parse(stamp.substring(10, 12)),
        int.parse(stamp.substring(12, 14)),
      );
      if (match.group(2) != null) {
        final offset =
            int.parse(match.group(3)!) * 60 + int.parse(match.group(4)!);
        value = value.subtract(
          Duration(minutes: match.group(2) == '+' ? offset : -offset),
        );
      }
      return value;
    } catch (_) {
      return null;
    }
  }

  String decode(String raw) {
    var value = raw
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'");
    return value
        .replaceAllMapped(RegExp(r'&#(x[0-9a-fA-F]+|\d+);'), (match) {
          final token = match.group(1)!;
          final code = token.startsWith('x')
              ? int.tryParse(token.substring(1), radix: 16)
              : int.tryParse(token);
          return code == null ? match.group(0)! : String.fromCharCode(code);
        })
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .trim();
  }

  final result = <String, Map<String, String>>{};
  final next = <String, ({DateTime start, String title})>{};
  final programme = RegExp(
    r'<programme\b([^>]*)>([\s\S]*?)</programme>',
    caseSensitive: false,
  );
  final attr = RegExp(r'''([A-Za-z0-9_-]+)\s*=\s*["']([^"']*)["']''');
  for (final item in programme.allMatches(xml).take(20000)) {
    final attrs = <String, String>{};
    for (final a in attr.allMatches(item.group(1)!))
      attrs[a.group(1)!.toLowerCase()] = a.group(2)!;
    final channel = (attrs['channel'] ?? '').trim();
    final start = parseTime(attrs['start'] ?? ''),
        stop = parseTime(attrs['stop'] ?? '');
    if (channel.isEmpty ||
        start == null ||
        stop == null ||
        !stop.isAfter(current))
      continue;
    final titleMatch = RegExp(
      r'<title(?:\s[^>]*)?>([\s\S]*?)</title>',
      caseSensitive: false,
    ).firstMatch(item.group(2)!);
    if (titleMatch == null) continue;
    final title = decode(titleMatch.group(1)!);
    if (title.isEmpty) continue;
    if (!start.isAfter(current) && stop.isAfter(current)) {
      result.putIfAbsent(channel, () => <String, String>{})['now'] = title;
    } else if (start.isAfter(current)) {
      final old = next[channel];
      if (old == null || start.isBefore(old.start))
        next[channel] = (start: start, title: title);
    }
  }
  for (final entry in next.entries)
    result.putIfAbsent(entry.key, () => <String, String>{})['next'] =
        entry.value.title;
  return result;
}
