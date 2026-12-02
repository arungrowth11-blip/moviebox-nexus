import 'dart:convert';

bool _isCredentialKey(String raw) {
  final key = raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  return const <String>{
    'username',
    'user',
    'password',
    'passwd',
    'pass',
    'token',
    'accesstoken',
    'refreshtoken',
    'auth',
    'authorization',
    'proxyauthorization',
    'apikey',
    'clientsecret',
    'secret',
    'jwt',
    'bearer',
    'session',
    'sessionid',
    'subscription',
    'subscriptionkey',
    'signature',
    'sig',
    'hmac',
    'cookie',
    'setcookie',
    'drmlicense',
    'drmlicence',
    'drmtoken',
    'drmsecret',
    'drmkey',
    'license',
    'licence',
    'licensekey',
    'licencekey',
    'licenseurl',
    'licenceurl',
    'licensetoken',
    'licencetoken',
    'drmlicenseurl',
    'drmlicenceurl',
    'sessioncookie',
    'cookietoken',
  }.contains(key);
}

bool playlistUriContainsCredentials(Uri uri) {
  if (uri.userInfo.isNotEmpty) return true;
  if (uri.queryParameters.keys.any(_isCredentialKey)) return true;
  if (uri.fragment.contains('=')) {
    try {
      if (Uri.splitQueryString(uri.fragment).keys.any(_isCredentialKey))
        return true;
    } catch (_) {}
  }
  final segments = uri.pathSegments.map((part) => part.toLowerCase()).toList();
  if (segments.any((segment) {
    final plain = segment.replaceFirst(RegExp(r'\.[a-z0-9]+$'), '');
    return RegExp(r'^[a-z0-9_-]{32,}$').hasMatch(plain);
  }))
    return true;
  for (final route in const ['live', 'movie', 'series']) {
    final index = segments.indexOf(route);
    if (index >= 0 && index + 2 < segments.length) return true;
  }
  return false;
}

bool playlistUriTransportIsSecure(Uri uri) =>
    !playlistUriContainsCredentials(uri) || uri.scheme.toLowerCase() == 'https';

bool playlistTextContainsCredentials(String contents) {
  for (final raw
      in contents.replaceFirst('\uFEFF', '').split(RegExp(r'\r?\n'))) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    if (line.startsWith('#EXTHTTP:')) {
      try {
        final decoded = jsonDecode(line.substring('#EXTHTTP:'.length).trim());
        if (decoded is! Map ||
            decoded.keys.any((key) => _isCredentialKey(key.toString())))
          return true;
      } catch (_) {
        return true;
      }
      continue;
    }
    if (line.startsWith('#EXTVLCOPT:')) {
      final value = line.substring('#EXTVLCOPT:'.length);
      final split = value.indexOf('=');
      if (split > 0) {
        final key = value.substring(0, split).trim().toLowerCase();
        if (key == 'http-cookie' ||
            key == 'http-header' ||
            key == 'http-headers')
          return true;
      }
      continue;
    }
    if (line.startsWith('#')) continue;
    final uri = Uri.tryParse(line);
    if (uri != null && playlistUriContainsCredentials(uri)) return true;
  }
  return false;
}

/// Public catalogues are cached only when the complete document is free
/// of credential-bearing URLs, auth directives and malformed header blocks.
bool publicPlaylistDocumentIsCacheable(String contents) {
  return contents.trim().isNotEmpty &&
      !playlistTextContainsCredentials(contents) &&
      !playlistTextHasMalformedAuthDirective(contents);
}

bool playlistTextHasMalformedAuthDirective(String contents) {
  for (final raw
      in contents.replaceFirst('\uFEFF', '').split(RegExp(r'\r?\n'))) {
    final line = raw.trim();
    if (!line.startsWith('#EXTHTTP:')) continue;
    try {
      final decoded = jsonDecode(line.substring('#EXTHTTP:'.length).trim());
      if (decoded is! Map) return true;
      for (final entry in decoded.entries) {
        final key = entry.key.toString().toLowerCase();
        if (!const {
          'user-agent',
          'referer',
          'referrer',
          'authorization',
          'proxy-authorization',
          'cookie',
          'set-cookie',
        }.contains(key))
          return true;
        if (entry.value is! String) return true;
      }
    } catch (_) {
      return true;
    }
  }
  return false;
}

bool mediaManifestDeclaresProtection(String contents) {
  for (final raw in contents.toLowerCase().split('\n')) {
    final line = raw.trim();
    if (line.startsWith('#ext-x-key:') ||
        line.startsWith('#ext-x-session-key:')) {
      final at = line.indexOf('method=');
      if (at < 0 || line.substring(at + 7).split(',').first.trim() != 'none')
        return true;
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
