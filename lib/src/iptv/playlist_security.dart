/// Detects credential-bearing playlist URLs without logging or persisting them.
bool playlistUriContainsCredentials(Uri uri) {
  if (uri.userInfo.isNotEmpty) return true;
  const credentialKeys = <String>{
    'username', 'user', 'password', 'pass', 'token', 'access_token',
    'auth', 'authorization', 'api_key', 'apikey', 'key',
  };
  if (uri.queryParameters.keys.any(
    (key) => credentialKeys.contains(key.toLowerCase()),
  )) {
    return true;
  }
  final segments = uri.pathSegments.map((part) => part.toLowerCase()).toList();
  for (final route in const <String>['live', 'movie', 'series']) {
    final index = segments.indexOf(route);
    if (index >= 0 && index + 2 < segments.length) return true;
  }
  return false;
}

/// Credential-bearing provider playlists must never send secrets over HTTP.
bool playlistUriTransportIsSecure(Uri uri) =>
    !playlistUriContainsCredentials(uri) || uri.scheme.toLowerCase() == 'https';

/// Detects credential-bearing HTTP(S) stream entries inside an M3U document.
bool playlistTextContainsCredentials(String contents) {
  for (final raw in contents.replaceFirst('\uFEFF', '').split(RegExp(r'\r?\n'))) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final uri = Uri.tryParse(line);
    if (uri != null && playlistUriContainsCredentials(uri)) return true;
  }
  return false;
}
