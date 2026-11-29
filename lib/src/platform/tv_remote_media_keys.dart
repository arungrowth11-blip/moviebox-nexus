import 'package:flutter/services.dart';

/// Dedicated media transport keys sent by Android TV remotes and keyboards.
enum TvRemotePlaybackCommand { toggle, play, pause }

/// Returns a transport command only for explicit media keys. OK/Enter/Space
/// remain handled by the player focus handler so their reveal/toggle behavior
/// is preserved.
TvRemotePlaybackCommand? tvRemotePlaybackCommandForKey(
  LogicalKeyboardKey key,
) {
  if (key == LogicalKeyboardKey.mediaPlayPause) {
    return TvRemotePlaybackCommand.toggle;
  }
  if (key == LogicalKeyboardKey.mediaPlay) {
    return TvRemotePlaybackCommand.play;
  }
  if (key == LogicalKeyboardKey.mediaPause) {
    return TvRemotePlaybackCommand.pause;
  }
  return null;
}
