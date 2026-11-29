import 'package:flutter/foundation.dart' as foundation;

/// Redacts source URLs, credentials, device paths and stream identifiers before
/// any player or app diagnostic message is written to the Android log.
String sanitizeMovieBoxLogMessage(Object? value) {
  var message = value?.toString() ?? '';
  final replacements = <RegExp, String>{
    RegExp(r'\bmagnet:\?[^\s<>"\']+', caseSensitive: false):
        '<redacted magnet>',
    RegExp(r'\b(?:https?|udp|rtsp|rtmp)://[^\s<>"\']+', caseSensitive: false):
        '<redacted URL>',
    RegExp(
      r'\b(?:access[_-]?token|refresh[_-]?token|token|authorization|password|passwd|pass|secret|api[_-]?key|username|user|sig|hmac|session(?:id)?|subscription(?:key)?|signature|clientsecret)\s*[:=]\s*[^&\s,;]+',
      caseSensitive: false,
    ): '<redacted credential>',
    RegExp(
      r'(?:/data/(?:user|user_de)/|/data/data/|/storage/emulated/|/storage/self/primary/|/mnt/sdcard/|/sdcard/)[^\s]+',
      caseSensitive: false,
    ): '<redacted path>',
    RegExp(r'\bBearer\s+[A-Za-z0-9._~+/-]+=*', caseSensitive: false):
        '<redacted bearer>',
    RegExp(
      r'(?<![A-Za-z0-9_-])[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}(?![A-Za-z0-9_-])',
    ): '<redacted token>',
    RegExp(r'\b(?:[0-9]{1,3}\.){3}[0-9]{1,3}\b'): '<redacted IP>',
    RegExp(r'\b[a-fA-F0-9]{40}\b'): '<redacted info-hash>',
    RegExp(r'\b[A-Z2-7]{32}\b', caseSensitive: false):
        '<redacted info-hash>',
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
