import 'package:flutter/foundation.dart' as foundation;

/// Redacts source URLs, credentials, device paths and stream identifiers before
/// any player or app diagnostic message is written to the Android log.
String sanitizeMovieBoxLogMessage(Object? value) {
  var message = value?.toString() ?? '';
  final replacements = <RegExp, String>{
    // Cookie headers may contain multiple semicolon-separated credentials.
    // Scrub the remainder of the physical log line, not only the first pair.
    RegExp(r'\b(?:cookie|set-cookie)\b[^\r\n]*', caseSensitive: false):
        '<redacted cookie header>',
    RegExp(r"""\bmagnet:\?[^\s<>"']+""", caseSensitive: false):
        '<redacted magnet>',
    RegExp(
      r"""\b(?:https?|udp|rtsp|rtmp)://[^\s<>"']+""",
      caseSensitive: false,
    ): '<redacted URL>',
    RegExp(
      r'(?<![A-Za-z0-9])(?:access[_-]?token|refresh[_-]?token|drm[_-]?(?:license|licence|token|secret|key|url|uri)|license(?:[_-]?(?:key|url|uri|token|secret))?|licence(?:[_-]?(?:key|url|uri|token|secret))?|session[_-]?cookie|cookie[_-]?token|token|authorization|proxy-authorization|password|passwd|pass|secret|api[_-]?key|username|user|session(?:id)?|subscription(?:key)?|signature|sig|hmac|clientsecret)\s*[:=]\s*(?:(?:Bearer|Basic)\s+)?[^&\s,;]+',
      caseSensitive: false,
    ): '<redacted credential>',
    RegExp(
      r'(?:/data/(?:user|user_de)/|/data/data/|/data/media/\d+/|/storage/emulated/|/storage/self/primary/|/storage/[A-Fa-f0-9-]{4,}/|/mnt/sdcard/|/sdcard/)[^\s]+',
      caseSensitive: false,
    ): '<redacted path>',
    RegExp(r'\b(?:[0-9]{1,3}\.){3}[0-9]{1,3}\b'): '<redacted IP>',
    RegExp(r'\b[a-fA-F0-9]{40}\b'): '<redacted info-hash>',
    RegExp(r'\bBearer\s+[A-Za-z0-9._~+/-]+=*', caseSensitive: false):
        '<redacted Bearer>',
    RegExp(
      r'(?<![A-Za-z0-9_-])[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}(?![A-Za-z0-9_-])',
    ): '<redacted JWT>',
    RegExp(r'\b[A-Z2-7]{32}\b', caseSensitive: false): '<redacted info-hash>',
    RegExp(
      r'(?:(?:[0-9a-f]{1,4}:){1,7}|:)(?::[0-9a-f]{1,4}){1,7}|::(?:[0-9a-f]{1,4}:){0,6}[0-9a-f]{1,4}',
      caseSensitive: false,
    ): '<redacted IP>',
  };
  replacements.forEach((pattern, replacement) {
    message = message.replaceAll(pattern, replacement);
  });
  return message;
}

/// Use instead of debugPrint for all application/player diagnostic messages.
void safeMovieBoxDebugPrint(Object? value) {
  foundation.debugPrint(sanitizeMovieBoxLogMessage(value));
}
