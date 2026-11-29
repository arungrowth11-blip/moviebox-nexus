/// Detects credential-bearing playlist URLs without logging or persisting them.
bool playlistUriContainsCredentials(Uri uri) {
  if (uri.userInfo.isNotEmpty) return true;

  const credentialKeys = <String>{
    'username',
    'user',
    'password',
    'pass',
    'token',
    'accesstoken',
    'auth',
    'authorization',
    'apikey',
    'key',
    'clientsecret',
    'secret',
    'refreshtoken',
    'jwt',
    'bearer',
    'session',
    'sessionid',
    'subscription',
    'subscriptionkey',
    'signature',
    'sig',
    'hmac',
  };

  String normalizeKey(String key) =>
      key.toLowerCase().replaceAll(RegExp(r'[-_]'), '');

  if (uri.queryParameters.keys.any(
    (key) => credentialKeys.contains(normalizeKey(key)),
  )) {
    return true;
  }

  final fragment = uri.fragment;
  if (fragment.contains('=')) {
    try {
      if (Uri.splitQueryString(
        fragment,
      ).keys.any((key) => credentialKeys.contains(normalizeKey(key)))) {
        return true;
      }
    } catch (_) {
      // Ignore non-query fragments; query and user-info checks still apply.
    }
  }

  final segments = uri.pathSegments.map((part) => part.toLowerCase()).toList();
  final hasOpaqueToken = segments.any((segment) {
    final withoutExtension = segment.replaceFirst(RegExp(r'\.[a-z0-9]+
    return RegExp(r'^[a-z0-9_-]{32,}$').hasMatch(withoutExtension);
  });
  if (hasOpaqueToken) return true;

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
  for (final raw
      in contents.replaceFirst('\uFEFF', '').split(RegExp(r'\r?\n'))) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final uri = Uri.tryParse(line);
    if (uri != null && playlistUriContainsCredentials(uri)) return true;
  }
  return false;
}

/// Detects manifest-level encryption/DRM declarations. This is an inspection
/// guard only: it never extracts keys, fetches licences, or attempts decryption.
bool mediaManifestDeclaresProtection(String contents) {
  for (final raw in contents.toLowerCase().split('\n')) {
    final line = raw.trim();
    if (line.startsWith('#ext-x-key:') ||
        line.startsWith('#ext-x-session-key:')) {
      final methodStart = line.indexOf('method=');
      if (methodStart < 0) return true;
      final method = line.substring(methodStart + 7).split(',').first.trim();
      if (method != 'none') return true;
    }
  }

  final lower = contents.toLowerCase();
  return lower.contains('skd://') ||
      lower.contains('<contentprotection') ||
      lower.contains('urn:mpeg:dash:mp4protection') ||
      lower.contains('com.widevine.alpha') ||
      lower.contains('com.microsoft.playready') ||
      lower.contains('com.apple.streamingkeydelivery') ||
      lower.contains('widevine') ||
      lower.contains('playready');
}
), '');
    return RegExp(r'^[a-z0-9_-]{32,}$').hasMatch(withoutExtension);
  });
  if (hasOpaqueToken) return true;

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
  for (final raw
      in contents.replaceFirst('\uFEFF', '').split(RegExp(r'\r?\n'))) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final uri = Uri.tryParse(line);
    if (uri != null && playlistUriContainsCredentials(uri)) return true;
  }
  return false;
}

/// Detects manifest-level encryption/DRM declarations. This is an inspection
/// guard only: it never extracts keys, fetches licences, or attempts decryption.
bool mediaManifestDeclaresProtection(String contents) {
  for (final raw in contents.toLowerCase().split('\n')) {
    final line = raw.trim();
    if (line.startsWith('#ext-x-key:') ||
        line.startsWith('#ext-x-session-key:')) {
      final methodStart = line.indexOf('method=');
      if (methodStart < 0) return true;
      final method = line.substring(methodStart + 7).split(',').first.trim();
      if (method != 'none') return true;
    }
  }

  final lower = contents.toLowerCase();
  return lower.contains('skd://') ||
      lower.contains('<contentprotection') ||
      lower.contains('urn:mpeg:dash:mp4protection') ||
      lower.contains('com.widevine.alpha') ||
      lower.contains('com.microsoft.playready') ||
      lower.contains('com.apple.streamingkeydelivery') ||
      lower.contains('widevine') ||
      lower.contains('playready');
}
