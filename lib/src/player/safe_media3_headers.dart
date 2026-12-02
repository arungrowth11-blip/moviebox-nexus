/// Header allowlist for BetterPlayer/Media3 network requests.
///
/// Media3 reuses DataSource request headers across HLS/DASH children and
/// redirects. Until a same-origin-aware DataSource.Factory is installed,
/// provider credentials and arbitrary addon headers must never be propagated.
Map<String, String> safeMedia3RequestHeaders(Map<String, String> headers) {
  const allowed = <String>{
    'accept',
    'accept-encoding',
    'range',
    'user-agent',
    'x-moviebox-torrent-stream',
  };
  return <String, String>{
    for (final entry in headers.entries)
      if (allowed.contains(entry.key.toLowerCase())) entry.key: entry.value,
  };
}
